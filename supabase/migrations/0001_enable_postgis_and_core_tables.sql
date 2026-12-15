-- ============================================================================
-- LOKA — Migration 0001: PostGIS, Enums, Core Tables & Metric Aggregation
-- Target: Supabase (PostgreSQL 15+ with PostGIS)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. Domain Enums
-- ----------------------------------------------------------------------------
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'outlet_level') THEN
    CREATE TYPE public.outlet_level AS ENUM ('abundant', 'moderate', 'scarce');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'noise_level') THEN
    CREATE TYPE public.noise_level AS ENUM ('quiet', 'moderate', 'lively');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'photo_category') THEN
    CREATE TYPE public.photo_category AS ENUM ('workspace', 'outlets', 'ambience', 'menu');
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 2. Profiles (Linked to Supabase Auth)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT NOT NULL,
  avatar_url TEXT,
  role_badge TEXT DEFAULT 'Kontributor WFC',
  contribution_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 3. Cafes (Core WFC Telemetry + PostGIS Location + Facility Flags)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.cafes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  tagline TEXT,
  address TEXT NOT NULL,
  district TEXT NOT NULL,
  city TEXT NOT NULL DEFAULT 'Semarang',
  location GEOGRAPHY(POINT, 4326) NOT NULL,

  -- Objective WFC Productivity Metrics
  avg_wifi_down_mbps NUMERIC(6, 1) NOT NULL DEFAULT 0 CHECK (avg_wifi_down_mbps >= 0),
  avg_wifi_up_mbps NUMERIC(6, 1) NOT NULL DEFAULT 0 CHECK (avg_wifi_up_mbps >= 0),
  wifi_stability_note TEXT,
  outlet_availability public.outlet_level NOT NULL DEFAULT 'moderate',
  outlet_notes TEXT,
  noise_level public.noise_level NOT NULL DEFAULT 'moderate',
  noise_notes TEXT,

  -- Pricing & Operating Hours
  min_menu_price_idr INTEGER NOT NULL DEFAULT 20000 CHECK (min_menu_price_idr >= 0),
  recommended_menu TEXT,
  open_time TIME NOT NULL DEFAULT '08:00',
  close_time TIME NOT NULL DEFAULT '22:00',
  is_24_hours BOOLEAN NOT NULL DEFAULT false,
  is_late_night BOOLEAN NOT NULL DEFAULT false, -- Buka >= 23:00 atau 24 jam

  -- Specific Facility Indicators (termasuk Musholla, AC/Outdoor, Parkir)
  has_musholla BOOLEAN NOT NULL DEFAULT false,
  musholla_notes TEXT,
  has_meeting_room BOOLEAN NOT NULL DEFAULT false,
  has_indoor_ac BOOLEAN NOT NULL DEFAULT true,
  has_outdoor_area BOOLEAN NOT NULL DEFAULT false,
  has_parking_motor BOOLEAN NOT NULL DEFAULT true,
  has_parking_car BOOLEAN NOT NULL DEFAULT false,
  seating_capacity INTEGER CHECK (seating_capacity IS NULL OR seating_capacity > 0),

  -- 24-element integer array [0..100] representing crowd density for hours 00..23
  peak_hours JSONB NOT NULL DEFAULT '[0,0,0,0,0,0,5,15,35,55,70,75,65,75,85,80,70,60,55,65,55,40,20,10]'::jsonb,
  cover_photo_url TEXT,

  -- Crowdsourced Trust Signals
  verified_count INTEGER NOT NULL DEFAULT 0,
  last_verified_at TIMESTAMPTZ,
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Spatial GIST index for fast ST_DWithin / ST_Distance queries
CREATE INDEX IF NOT EXISTS idx_cafes_location_gist ON public.cafes USING GIST (location);
CREATE INDEX IF NOT EXISTS idx_cafes_city_district ON public.cafes (city, district);
CREATE INDEX IF NOT EXISTS idx_cafes_wfc_filters ON public.cafes (
  avg_wifi_down_mbps,
  outlet_availability,
  noise_level,
  min_menu_price_idr,
  has_musholla,
  is_late_night
);

-- ----------------------------------------------------------------------------
-- 4. Cafe Photos (Categorized Workspace Documentation)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.cafe_photos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cafe_id UUID NOT NULL REFERENCES public.cafes(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  caption TEXT,
  category public.photo_category NOT NULL DEFAULT 'workspace',
  uploaded_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_cafe_photos_cafe_id ON public.cafe_photos (cafe_id, category);

-- ----------------------------------------------------------------------------
-- 5. Crowdsourced Real-Time Reports (Wi-Fi, Outlets, Noise Check-ins)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.cafe_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cafe_id UUID NOT NULL REFERENCES public.cafes(id) ON DELETE CASCADE,
  user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  reporter_name TEXT NOT NULL DEFAULT 'Warga WFC',
  wifi_down_mbps NUMERIC(6, 1) CHECK (wifi_down_mbps IS NULL OR wifi_down_mbps >= 0),
  wifi_up_mbps NUMERIC(6, 1) CHECK (wifi_up_mbps IS NULL OR wifi_up_mbps >= 0),
  outlet_availability public.outlet_level,
  noise_level public.noise_level,
  note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_cafe_reports_cafe_recent
  ON public.cafe_reports (cafe_id, created_at DESC);

-- ----------------------------------------------------------------------------
-- 6. User Spot Collections (Bookmarks — Ready for Tahap 2)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.collections (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  icon_name TEXT NOT NULL DEFAULT 'bookmark',
  description TEXT,
  is_default BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_collections_user ON public.collections (user_id);

CREATE TABLE IF NOT EXISTS public.collection_items (
  collection_id UUID NOT NULL REFERENCES public.collections(id) ON DELETE CASCADE,
  cafe_id UUID NOT NULL REFERENCES public.cafes(id) ON DELETE CASCADE,
  personal_note TEXT,
  saved_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (collection_id, cafe_id)
);

-- ----------------------------------------------------------------------------
-- 7. Trigger: Auto-update Cafe Averages When Community Reports Arrive
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.recalculate_cafe_wfc_metrics()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_avg_down NUMERIC(6, 1);
  v_avg_up NUMERIC(6, 1);
  v_count INTEGER;
BEGIN
  SELECT
    COALESCE(ROUND(AVG(wifi_down_mbps)::numeric, 1), 0),
    COALESCE(ROUND(AVG(wifi_up_mbps)::numeric, 1), 0),
    COUNT(*)
  INTO v_avg_down, v_avg_up, v_count
  FROM (
    SELECT wifi_down_mbps, wifi_up_mbps
    FROM public.cafe_reports
    WHERE cafe_id = NEW.cafe_id
      AND wifi_down_mbps IS NOT NULL
    ORDER BY created_at DESC
    LIMIT 25
  ) recent_reports;

  UPDATE public.cafes
  SET
    avg_wifi_down_mbps = CASE WHEN v_count > 0 THEN v_avg_down ELSE avg_wifi_down_mbps END,
    avg_wifi_up_mbps = CASE WHEN v_count > 0 THEN v_avg_up ELSE avg_wifi_up_mbps END,
    outlet_availability = COALESCE(NEW.outlet_availability, outlet_availability),
    noise_level = COALESCE(NEW.noise_level, noise_level),
    verified_count = verified_count + 1,
    last_verified_at = NEW.created_at,
    updated_at = now()
  WHERE id = NEW.cafe_id;

  IF NEW.user_id IS NOT NULL THEN
    UPDATE public.profiles
    SET contribution_count = contribution_count + 1
    WHERE id = NEW.user_id;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_cafe_reports_recalculate ON public.cafe_reports;
CREATE TRIGGER trg_cafe_reports_recalculate
AFTER INSERT ON public.cafe_reports
FOR EACH ROW
EXECUTE FUNCTION public.recalculate_cafe_wfc_metrics();

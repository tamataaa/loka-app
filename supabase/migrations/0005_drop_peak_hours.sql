-- ============================================================================
-- LOKA — Migration 0005: Hapus Data & Kolom Grafik Jam Ramai (peak_hours)
-- Jalankan di Supabase SQL Editor untuk menghapus kolom `peak_hours` dan
-- memperbarui fungsi RPC `get_nearby_wfc_cafes`.
-- ============================================================================

DROP FUNCTION IF EXISTS public.get_nearby_wfc_cafes(
  DOUBLE PRECISION,
  DOUBLE PRECISION,
  DOUBLE PRECISION,
  NUMERIC,
  public.outlet_level[],
  public.noise_level[],
  INTEGER,
  BOOLEAN,
  BOOLEAN,
  BOOLEAN,
  BOOLEAN,
  TEXT
);

ALTER TABLE public.cafes
  DROP COLUMN IF EXISTS peak_hours;

CREATE OR REPLACE FUNCTION public.get_nearby_wfc_cafes(
  user_lat DOUBLE PRECISION,
  user_lng DOUBLE PRECISION,
  radius_meters DOUBLE PRECISION DEFAULT 15000,
  min_wifi_mbps NUMERIC DEFAULT 0,
  outlet_levels public.outlet_level[] DEFAULT NULL,
  noise_levels public.noise_level[] DEFAULT NULL,
  max_min_price_idr INTEGER DEFAULT NULL,
  only_late_night BOOLEAN DEFAULT false,
  only_with_musholla BOOLEAN DEFAULT false,
  only_with_meeting_room BOOLEAN DEFAULT false,
  only_indoor_ac BOOLEAN DEFAULT false,
  search_query TEXT DEFAULT NULL
)
RETURNS TABLE (
  id UUID,
  name TEXT,
  slug TEXT,
  tagline TEXT,
  address TEXT,
  district TEXT,
  city TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  distance_meters DOUBLE PRECISION,
  avg_wifi_down_mbps NUMERIC,
  avg_wifi_up_mbps NUMERIC,
  wifi_stability_note TEXT,
  outlet_availability public.outlet_level,
  outlet_notes TEXT,
  noise_level public.noise_level,
  noise_notes TEXT,
  min_menu_price_idr INTEGER,
  recommended_menu TEXT,
  open_time TEXT,
  close_time TEXT,
  is_24_hours BOOLEAN,
  is_late_night BOOLEAN,
  has_musholla BOOLEAN,
  musholla_notes TEXT,
  has_meeting_room BOOLEAN,
  has_indoor_ac BOOLEAN,
  has_outdoor_area BOOLEAN,
  has_parking_motor BOOLEAN,
  has_parking_car BOOLEAN,
  seating_capacity INTEGER,
  cover_photo_url TEXT,
  verified_count INTEGER,
  last_verified_at TIMESTAMPTZ,
  photos JSONB,
  recent_reports JSONB
)
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $$
  WITH user_point AS (
    SELECT ST_SetSRID(ST_MakePoint(user_lng, user_lat), 4326)::geography AS geog
  )
  SELECT
    c.id,
    c.name,
    c.slug,
    c.tagline,
    c.address,
    c.district,
    c.city,
    ST_Y(c.location::geometry) AS latitude,
    ST_X(c.location::geometry) AS longitude,
    ROUND(ST_Distance(c.location, up.geog)::numeric, 1)::double precision AS distance_meters,
    c.avg_wifi_down_mbps,
    c.avg_wifi_up_mbps,
    c.wifi_stability_note,
    c.outlet_availability,
    c.outlet_notes,
    c.noise_level,
    c.noise_notes,
    c.min_menu_price_idr,
    c.recommended_menu,
    to_char(c.open_time, 'HH24:MI') AS open_time,
    to_char(c.close_time, 'HH24:MI') AS close_time,
    c.is_24_hours,
    c.is_late_night,
    c.has_musholla,
    c.musholla_notes,
    c.has_meeting_room,
    c.has_indoor_ac,
    c.has_outdoor_area,
    c.has_parking_motor,
    c.has_parking_car,
    c.seating_capacity,
    c.cover_photo_url,
    c.verified_count,
    c.last_verified_at,
    COALESCE(
      (
        SELECT jsonb_agg(
          jsonb_build_object(
            'id', p.id,
            'url', p.url,
            'caption', p.caption,
            'category', p.category
          )
          ORDER BY p.created_at DESC
        )
        FROM public.cafe_photos p
        WHERE p.cafe_id = c.id
      ),
      '[]'::jsonb
    ) AS photos,
    COALESCE(
      (
        SELECT jsonb_agg(r_obj)
        FROM (
          SELECT jsonb_build_object(
            'id', r.id,
            'reporter_name', r.reporter_name,
            'wifi_down_mbps', r.wifi_down_mbps,
            'wifi_up_mbps', r.wifi_up_mbps,
            'outlet_availability', r.outlet_availability,
            'noise_level', r.noise_level,
            'note', r.note,
            'created_at', r.created_at
          ) AS r_obj
          FROM public.cafe_reports r
          WHERE r.cafe_id = c.id
          ORDER BY r.created_at DESC
          LIMIT 5
        ) latest
      ),
      '[]'::jsonb
    ) AS recent_reports
  FROM public.cafes c
  CROSS JOIN user_point up
  WHERE ST_DWithin(c.location, up.geog, radius_meters)
    AND c.avg_wifi_down_mbps >= COALESCE(min_wifi_mbps, 0)
    AND (outlet_levels IS NULL OR cardinality(outlet_levels) = 0 OR c.outlet_availability = ANY(outlet_levels))
    AND (noise_levels IS NULL OR cardinality(noise_levels) = 0 OR c.noise_level = ANY(noise_levels))
    AND (max_min_price_idr IS NULL OR c.min_menu_price_idr <= max_min_price_idr)
    AND (NOT only_late_night OR c.is_late_night = true OR c.is_24_hours = true)
    AND (NOT only_with_musholla OR c.has_musholla = true)
    AND (NOT only_with_meeting_room OR c.has_meeting_room = true)
    AND (NOT only_indoor_ac OR c.has_indoor_ac = true)
    AND (
      search_query IS NULL
      OR btrim(search_query) = ''
      OR c.name ILIKE '%' || btrim(search_query) || '%'
      OR c.district ILIKE '%' || btrim(search_query) || '%'
      OR c.address ILIKE '%' || btrim(search_query) || '%'
    )
  ORDER BY distance_meters ASC, c.avg_wifi_down_mbps DESC;
$$;

GRANT EXECUTE ON FUNCTION public.get_nearby_wfc_cafes(
  DOUBLE PRECISION,
  DOUBLE PRECISION,
  DOUBLE PRECISION,
  NUMERIC,
  public.outlet_level[],
  public.noise_level[],
  INTEGER,
  BOOLEAN,
  BOOLEAN,
  BOOLEAN,
  BOOLEAN,
  TEXT
) TO anon, authenticated;

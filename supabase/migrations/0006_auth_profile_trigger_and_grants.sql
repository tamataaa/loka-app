-- ============================================================================
-- LOKA — Migration 0006: Auto-create Profile on Auth Signup & Explicit Grants
-- Jalankan di Supabase SQL Editor agar user baru (Email/Password maupun Google)
-- otomatis memiliki baris di `public.profiles` sebelum mengirim laporan WFC.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name, avatar_url)
  VALUES (
    NEW.id,
    COALESCE(
      NULLIF(TRIM(NEW.raw_user_meta_data->>'full_name'), ''),
      NULLIF(TRIM(NEW.raw_user_meta_data->>'name'), ''),
      NULLIF(split_part(COALESCE(NEW.email, ''), '@', 1), ''),
      'Warga WFC'
    ),
    COALESCE(
      NEW.raw_user_meta_data->>'avatar_url',
      NEW.raw_user_meta_data->>'picture'
    )
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.handle_new_user();

-- Backfill user lama yang sudah ada di auth.users tapi belum punya profile
INSERT INTO public.profiles (id, display_name, avatar_url)
SELECT
  u.id,
  COALESCE(
    NULLIF(TRIM(u.raw_user_meta_data->>'full_name'), ''),
    NULLIF(TRIM(u.raw_user_meta_data->>'name'), ''),
    NULLIF(split_part(COALESCE(u.email, ''), '@', 1), ''),
    'Warga WFC'
  ),
  COALESCE(
    u.raw_user_meta_data->>'avatar_url',
    u.raw_user_meta_data->>'picture'
  )
FROM auth.users u
ON CONFLICT (id) DO NOTHING;

-- Pastikan role authenticated memiliki hak tulis sesuai policy RLS (Migration 0003)
GRANT USAGE ON SCHEMA public TO anon, authenticated;

GRANT INSERT, UPDATE ON TABLE
  public.profiles,
  public.cafes
TO authenticated;

GRANT INSERT ON TABLE
  public.cafe_reports,
  public.cafe_photos
TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.collections,
  public.collection_items
TO authenticated;

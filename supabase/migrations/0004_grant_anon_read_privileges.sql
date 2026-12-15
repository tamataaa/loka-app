-- ============================================================================
-- LOKA — Migration 0004: Explicit Schema, Table & RPC Grants for anon/authenticated
-- Memperbaiki error PostgREST 42501 ("permission denied for table cafes")
-- agar role `anon` dan `authenticated` dapat membaca data spot WFC & memanggil
-- RPC `get_nearby_wfc_cafes` sesuai policy RLS pada Migration 0003.
-- ============================================================================

GRANT USAGE ON SCHEMA public TO anon, authenticated;

GRANT SELECT ON TABLE
  public.profiles,
  public.cafes,
  public.cafe_photos,
  public.cafe_reports
TO anon, authenticated;

GRANT INSERT, UPDATE ON TABLE
  public.profiles,
  public.cafes
TO authenticated;

GRANT INSERT ON TABLE
  public.cafe_photos,
  public.cafe_reports
TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.collections,
  public.collection_items
TO authenticated;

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

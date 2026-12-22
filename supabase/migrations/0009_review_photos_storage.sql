-- ============================================================================
-- LOKA — Migration 0009: Foto Ulasan Kafe & Bucket Storage `review-photos`
-- Jalankan di Supabase SQL Editor untuk mengaktifkan upload foto suasana kafe
-- pada halaman Kontribusi & Rating.
-- ============================================================================

-- 1. Tambahkan kolom photo_url pada tabel cafe_reviews
ALTER TABLE public.cafe_reviews
  ADD COLUMN IF NOT EXISTS photo_url TEXT;

-- 2. Buat bucket Storage publik `review-photos` (maks 5 MB, JPEG/PNG/WebP)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'review-photos',
  'review-photos',
  true,
  5242880,
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- 3. Kebijakan RLS untuk `storage.objects` pada bucket `review-photos`
DROP POLICY IF EXISTS "Review photos are publicly readable" ON storage.objects;
CREATE POLICY "Review photos are publicly readable"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'review-photos');

DROP POLICY IF EXISTS "Authenticated users can upload own review photos" ON storage.objects;
CREATE POLICY "Authenticated users can upload own review photos"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'review-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "Users can update own review photos" ON storage.objects;
CREATE POLICY "Users can update own review photos"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'review-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
  )
  WITH CHECK (
    bucket_id = 'review-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "Users can delete own review photos" ON storage.objects;
CREATE POLICY "Users can delete own review photos"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'review-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

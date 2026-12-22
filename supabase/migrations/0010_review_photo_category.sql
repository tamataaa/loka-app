-- ============================================================================
-- LOKA — Migration 0010: Tambahkan Kolom photo_category pada cafe_reviews
-- Jalankan di Supabase SQL Editor untuk menyimpan hasil klasifikasi otomatis
-- ML Kit (atau koreksi manual pengguna) untuk foto ulasan kafe.
-- ============================================================================

ALTER TABLE public.cafe_reviews
  ADD COLUMN IF NOT EXISTS photo_category TEXT;

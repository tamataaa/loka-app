-- ============================================================================
-- LOKA — Migration 0007: Cafe Ratings & Reviews (`public.cafe_reviews`)
-- Jalankan di Supabase SQL Editor untuk mengaktifkan fitur penilaian bintang
-- (1-5) dan ulasan kunjungan kafe di menu Kontribusi.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.cafe_reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cafe_id UUID NOT NULL REFERENCES public.cafes(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reviewer_name TEXT NOT NULL DEFAULT 'Warga WFC',
  rating SMALLINT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  review_text TEXT,
  visited_at DATE NOT NULL DEFAULT CURRENT_DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (cafe_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_cafe_reviews_cafe_recent
  ON public.cafe_reviews (cafe_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_cafe_reviews_user_recent
  ON public.cafe_reviews (user_id, updated_at DESC);

-- Auto-update `updated_at` timestamp on edits
CREATE OR REPLACE FUNCTION public.set_cafe_review_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_cafe_reviews_updated_at ON public.cafe_reviews;
CREATE TRIGGER trg_cafe_reviews_updated_at
BEFORE UPDATE ON public.cafe_reviews
FOR EACH ROW
EXECUTE FUNCTION public.set_cafe_review_updated_at();

-- Increment contributor counter when a new review is created
CREATE OR REPLACE FUNCTION public.increment_profile_on_new_review()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.profiles
  SET contribution_count = contribution_count + 1
  WHERE id = NEW.user_id;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_cafe_reviews_profile_count ON public.cafe_reviews;
CREATE TRIGGER trg_cafe_reviews_profile_count
AFTER INSERT ON public.cafe_reviews
FOR EACH ROW
EXECUTE FUNCTION public.increment_profile_on_new_review();

-- Row Level Security (RLS)
ALTER TABLE public.cafe_reviews ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Cafe reviews are publicly readable" ON public.cafe_reviews;
CREATE POLICY "Cafe reviews are publicly readable"
  ON public.cafe_reviews FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Authenticated users can insert own reviews" ON public.cafe_reviews;
CREATE POLICY "Authenticated users can insert own reviews"
  ON public.cafe_reviews FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own reviews" ON public.cafe_reviews;
CREATE POLICY "Users can update own reviews"
  ON public.cafe_reviews FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete own reviews" ON public.cafe_reviews;
CREATE POLICY "Users can delete own reviews"
  ON public.cafe_reviews FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- Explicit table grants
GRANT SELECT ON TABLE public.cafe_reviews TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.cafe_reviews TO authenticated;

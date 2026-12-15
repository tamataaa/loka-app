-- ============================================================================
-- LOKA — Migration 0003: Row Level Security (RLS) Policies
-- ============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cafes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cafe_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cafe_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collection_items ENABLE ROW LEVEL SECURITY;

-- Profiles
CREATE POLICY "Public profiles are viewable by everyone"
  ON public.profiles FOR SELECT
  USING (true);

CREATE POLICY "Users can insert own profile"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id);

-- Cafes (Public read, authenticated crowdsourced insert/update)
CREATE POLICY "Cafes are publicly readable"
  ON public.cafes FOR SELECT
  USING (true);

CREATE POLICY "Authenticated users can contribute new cafes"
  ON public.cafes FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = created_by);

CREATE POLICY "Contributors can update cafes they created"
  ON public.cafes FOR UPDATE
  TO authenticated
  USING (auth.uid() = created_by);

-- Cafe Photos
CREATE POLICY "Cafe photos are publicly readable"
  ON public.cafe_photos FOR SELECT
  USING (true);

CREATE POLICY "Authenticated users can upload cafe photos"
  ON public.cafe_photos FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = uploaded_by);

-- Cafe Reports (Real-time Wi-Fi & outlet check-ins)
CREATE POLICY "Cafe reports are publicly readable"
  ON public.cafe_reports FOR SELECT
  USING (true);

CREATE POLICY "Authenticated users can submit reports"
  ON public.cafe_reports FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

-- Collections (Private per user)
CREATE POLICY "Users view own collections"
  ON public.collections FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users create own collections"
  ON public.collections FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users update own collections"
  ON public.collections FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users delete own collections"
  ON public.collections FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- Collection Items (Scoped via parent collection owner)
CREATE POLICY "Users view own collection items"
  ON public.collection_items FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.collections col
      WHERE col.id = collection_items.collection_id
        AND col.user_id = auth.uid()
    )
  );

CREATE POLICY "Users manage own collection items"
  ON public.collection_items FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.collections col
      WHERE col.id = collection_items.collection_id
        AND col.user_id = auth.uid()
    )
  );

CREATE POLICY "Users delete own collection items"
  ON public.collection_items FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.collections col
      WHERE col.id = collection_items.collection_id
        AND col.user_id = auth.uid()
    )
  );

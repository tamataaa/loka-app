# Loka — Aplikasi Pencari Spot Nongkrong & WFC

**Loka** adalah aplikasi mobile berbasis lokasi yang dirancang untuk mahasiswa, freelancer, dan pekerja remote guna menemukan kafe serta spot Work From Cafe (WFC) berdasarkan indikator produktivitas objektif: kecepatan Wi-Fi (Mbps), ketersediaan colokan, tingkat kebisingan, kisaran harga menu termurah, jam buka larut malam, serta fasilitas pendukung seperti **Musholla**, ruang meeting, AC/outdoor, dan parkir.

## Tech Stack
- **Framework**: Flutter & Dart
- **State Management**: Riverpod (`flutter_riverpod`)
- **Backend & Database**: Supabase (PostgreSQL + PostGIS)
- **Peta Interaktif**: `flutter_map` (Leaflet-style native OpenStreetMap / CARTO tiles)
- **Visualisasi Data**: `fl_chart` (Grafik Jam Ramai / Peak Hours)
- **Routing**: `go_router`

## Status Implementasi
- **Tahap 1 (Selesai)**:
  - Eksplorasi Peta Real-Time (default area **Kota Semarang**, marker kecepatan Mbps + ikon Musholla, karosel kartu sinkron, toggle Peta/Daftar, dukungan GPS)
  - Filter WFC Presisi (chip filter cepat + bottom sheet: Wi-Fi min Mbps, colokan, kebisingan, harga menu termurah, buka larut/24 jam, **Musholla**, ruang meeting, indoor AC, urutan hasil)
  - Profil Kafe Berbasis Data (galeri foto per kategori, performa Wi-Fi unduh/unggah, info colokan & kebisingan, status & catatan **Musholla**, grafik jam ramai interaktif, log laporan komunitas, tombol buka rute)
  - Migrasi SQL Supabase lengkap (`0001`–`0003` PostGIS + Trigger + RPC + RLS) & `seed.sql` 10 spot **Kota Semarang**
- **Tahap 2 (Berikutnya)**:
  - Autentikasi Supabase, Kontribusi Komunitas (tambah spot + update Wi-Fi/colokan real-time), dan Koleksi Spot (Bookmarks).

## Cara Menjalankan Aplikasi

### 1. Mode Langsung Jalan (Data Seed Kota Semarang)
Tanpa perlu kredensial Supabase, aplikasi otomatis memakai `MockCafeRepository` berisi 10 spot WFC Kota Semarang:
```bash
flutter pub get
flutter run
```
Untuk mencoba di browser Chrome:
```bash
flutter run -d chrome
```

### 2. Menghubungkan ke Supabase (PostgreSQL + PostGIS)
1. Buat project baru di [Supabase Dashboard](https://supabase.com/dashboard).
2. Buka **SQL Editor** dan jalankan file berikut secara berurutan:
   - `supabase/migrations/0001_enable_postgis_and_core_tables.sql`
   - `supabase/migrations/0002_rpc_nearby_wfc_cafes.sql`
   - `supabase/migrations/0003_rls_policies.sql`
   - `supabase/seed.sql`
3. Ambil **Project URL** dan **Anon Public Key** dari *Project Settings → API*, lalu jalankan:
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

## Menghubungkan ke Repositori GitHub via Terminal
Project sudah diinisialisasi dengan `git init -b main`. Jalankan dari folder `D:\loka`:
```bash
git add .
git commit -m "feat: initialize Loka Tahap 1 (Map, WFC Filter, Cafe Detail, PostGIS Semarang)"
git remote add origin https://github.com/<username>/<repo>.git
git push -u origin main
```

## Verifikasi & Pengujian
```bash
flutter analyze
flutter test
```

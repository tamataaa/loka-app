# Loka — Aplikasi Pencari Spot Nongkrong & WFC

**Loka** adalah aplikasi mobile berbasis lokasi yang dirancang untuk mahasiswa, freelancer, dan pekerja remote guna menemukan kafe serta spot Work From Cafe (WFC) berdasarkan indikator produktivitas objektif: kecepatan Wi-Fi (Mbps), ketersediaan colokan, tingkat kebisingan, kisaran harga menu termurah, jam buka larut malam, serta fasilitas pendukung seperti **Musholla**, ruang meeting, AC/outdoor, dan parkir.

## Tech Stack
- **Framework**: Flutter & Dart
- **State Management**: Riverpod (`flutter_riverpod`)
- **Backend & Database**: Supabase (PostgreSQL + PostGIS + Auth)
- **Peta Interaktif**: `flutter_map` (OpenStreetMap tiles)
- **Routing**: `go_router`

## Status Implementasi
- **Tahap 1 (Selesai)**:
  - Eksplorasi Peta Real-Time (default area **Kota Semarang**, marker kecepatan Mbps + ikon Musholla, karosel kartu sinkron, toggle Peta/Daftar, dukungan GPS)
  - Filter WFC Presisi (chip filter cepat + bottom sheet: Wi-Fi min Mbps, colokan, kebisingan, harga menu termurah, buka larut/24 jam, **Musholla**, ruang meeting, indoor AC, urutan hasil)
  - Profil Kafe Berbasis Data (galeri foto per kategori, performa Wi-Fi unduh/unggah, info colokan & kebisingan, status & catatan **Musholla**, log laporan komunitas, tombol buka rute)
  - Migrasi SQL Supabase lengkap + `seed.sql` berisi **57 spot kafe aktif Kota Semarang**
- **Tahap 2 (Selesai)**:
  - Navigasi 5 tab terpisah: **Jelajah**, **Speedtest**, **Koleksi**, **Kontribusi**, dan **Profil**
  - Autentikasi Supabase di tab **Profil** (Email/Password dengan konfirmasi email via deep link `id.loka.loka://login-callback` & tombol kirim ulang konfirmasi, serta Google OAuth PKCE)
  - Wi-Fi Speedtest Otomatis in-app (ping, download, upload via Cloudflare endpoints) terintegrasi ke form laporan kondisi WFC di tab **Speedtest** (`public.cafe_reports`)
  - **Koleksi Spot (Bookmarks)** terintegrasi Supabase (`public.collections` & `public.collection_items`) lengkap dengan CRUD koleksi, template Semarang, bottom sheet simpan dari detail kafe, dan halaman detail koleksi
  - Penilaian bintang (1–5) & ulasan kunjungan kafe di tab **Kontribusi** (`public.cafe_reviews`) beserta riwayat edit/hapus
  - Pointer lokasi GPS user real-time (lingkaran akurasi meter, pulse radar, arah hadap/heading cone, mode follow-user, & stabilized query anchor)
  - Rute jalan **di dalam aplikasi Loka** menggunakan `flutter_map` (`PolylineLayer`) & OSRM dengan mode Motor/Mobil & Jalan Kaki serta panduan langkah belok Bahasa Indonesia

## Cara Menjalankan Aplikasi

### 1. Siapkan File `.env`
Karena `pubspec.yaml` memuat `.env` sebagai asset Flutter, salin template terlebih dahulu setelah clone:
```powershell
Copy-Item .env.example .env
```
- Kosongkan nilainya jika ingin menjalankan aplikasi dengan **Data Seed Kota Semarang** (`MockCafeRepository`).
- Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` (atau `SUPABASE_PUBLISHABLE_KEY`) jika ingin terhubung ke project Supabase asli.

### 2. Jalankan Aplikasi
```bash
flutter pub get
flutter run
```
Untuk mencoba di browser Chrome:
```bash
flutter run -d chrome
```

### 3. Setup Database Supabase (PostgreSQL + PostGIS)
1. Buat project baru di [Supabase Dashboard](https://supabase.com/dashboard).
2. Buka **SQL Editor** dan jalankan file berikut secara berurutan:
   - `supabase/migrations/0001_enable_postgis_and_core_tables.sql`
   - `supabase/migrations/0002_rpc_nearby_wfc_cafes.sql`
   - `supabase/migrations/0003_rls_policies.sql`
   - `supabase/migrations/0004_grant_anon_read_privileges.sql`
   - `supabase/migrations/0005_drop_peak_hours.sql`
   - `supabase/migrations/0006_auth_profile_trigger_and_grants.sql`
   - `supabase/migrations/0007_cafe_ratings_and_reviews.sql`
   - `supabase/seed.sql`
3. Pada **Authentication → URL Configuration → Redirect URLs**, daftarkan:
   - `id.loka.loka://login-callback`
4. (Opsional) Pada **Authentication → Providers**, aktifkan **Google** jika ingin memakai Google Sign-In.

## Push ke GitHub
```powershell
git add .
git commit -m "feat: add auth, speedtest reports, collections, ratings, live GPS, and in-app routing"
git push
```

## Verifikasi & Pengujian
```bash
flutter analyze
flutter test
```

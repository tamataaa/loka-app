# Loka — Aplikasi Pencari Spot Nongkrong & Work From Cafe (WFC)

**Loka** adalah aplikasi mobile berbasis lokasi untuk mahasiswa, freelancer, dan pekerja remote dalam menemukan kafe serta spot Work From Cafe (WFC) di **Kota Semarang** berdasarkan indikator produktivitas objektif: kecepatan Wi-Fi (Mbps), ketersediaan colokan listrik, tingkat kebisingan, harga menu termurah, jam operasional larut malam / 24 jam, serta fasilitas pendukung seperti **Musholla**, ruang meeting, AC/outdoor, dan parkir.

---

## Status Implementasi

| Tahap | Ruang Lingkup | Status |
| :--- | :--- | :---: |
| **Tahap 1** | Eksplorasi Peta Real-Time, Filter WFC Presisi, Profil Kafe Berbasis Data & Seed 57 Spot Semarang | Selesai |
| **Tahap 2** | Navigasi 5 Tab, Auth Supabase (Email + Google OAuth), Koleksi Spot, Rating & Ulasan, Live GPS & Rute In-App | Selesai |
| **Tahap 3** | Design System & Splash Screen, Floating Navigation Bar, Radial Speed Gauge, Deteksi Koneksi & ISP Otomatis | Selesai |

### Tahap 1 — Eksplorasi Peta & Filter WFC
- **Peta Interaktif Real-Time** (`flutter_map` + OpenStreetMap) dengan area default Kota Semarang, pin **ikon cangkir kopi** (nama kafe otomatis muncul saat zoom-in `>= 14.2` dan tersembunyi saat zoom-out), karosel kartu preview sinkron, serta toggle tampilan **Peta / Daftar**.
- **Filter WFC Presisi** (quick filter chips + bottom sheet): kecepatan Wi-Fi minimum (Mbps), ketersediaan colokan, tingkat kebisingan, batas harga menu termurah, buka larut / 24 jam, **Musholla**, ruang meeting, indoor AC, dan urutan hasil.
- **Detail Kafe Berbasis Data**: galeri foto per kategori, kartu **Performa Wi-Fi Terukur** (unduh/unggah & badge **Provider ISP** terbaru), grid colokan & kebisingan, status & catatan Musholla, fasilitas pendukung, laporan kondisi komunitas, dan penilaian pengunjung.
- **Dataset Semarang**: migrasi SQL Supabase lengkap + `seed.sql` berisi **57 spot kafe aktif Kota Semarang**.

### Tahap 2 — Autentikasi, Kontribusi, Koleksi, GPS & Rute In-App
- **Navigasi 5 Tab Terpisah**: **Jelajah**, **Speedtest**, **Koleksi**, **Kontribusi**, dan **Profil** (mendukung `NavigationRail` otomatis untuk layar lebar `>= 720 px`).
- **Autentikasi Supabase** di tab **Profil**: Email/Password dengan konfirmasi email melalui deep link `id.loka.loka://login-callback` & tombol kirim ulang konfirmasi, serta **Google Sign-In (OAuth PKCE)**.
- **Koleksi Spot (Bookmarks)** terintegrasi Supabase (`public.collections` & `public.collection_items`): CRUD koleksi pribadi, template koleksi Semarang, bottom sheet simpan dari halaman Detail Kafe, dan halaman detail koleksi.
- **Kontribusi & Rating**: penilaian bintang (1–5) & ulasan kunjungan kafe (`public.cafe_reviews`) lengkap dengan riwayat edit dan hapus.
- **Live GPS Beacon**: pointer lokasi pengguna real-time dengan lingkaran akurasi meter, pulse radar, arah hadap (*heading cone*), mode *follow-user*, dan *stabilized query anchor* (~110 m).
- **Rute di Dalam Aplikasi**: `PolylineLayer` pada `flutter_map` menggunakan FOSSGIS OSRM (`routed-car` / `routed-foot` + anti-detour non-tol) dengan kalibrasi ETA perkotaan dan panduan langkah belok Bahasa Indonesia tanpa keluar ke Google Maps.

### Tahap 3 — Design System, Floating Nav Bar, Speed Gauge & Deteksi ISP
- **Design System & Dark Mode** (`loka_tokens.dart`, `loka_theme.dart`): palet Warm Off-White, kartu putih bersih, aksen Signal Teal / Matcha, serta aksen hangat kopi/amber beserta mode gelap yang selaras.
- **Branding & Splash Screen**: aset logo & ikon launcher adaptif Android/iOS (`flutter_launcher_icons`) serta halaman `SplashScreen` (`/splash`) dengan tombol **Mulai Jelajah** dan transisi otomatis.
- **Floating Frosted-Glass Bottom Navigation Bar**: `extendBody: true` dengan efek blur (`BackdropFilter`), clearance padding bawah dinamis di seluruh tab, serta `useRootNavigator: true` agar modal sheet tampil di atas floating bar.
- **Radial Speedometer (`LokaSpeedGauge`)**: `CustomPainter` beranimasi dengan skala non-linear `0, 5, 10, 50, 100, 250, 500, 1000 Mbps`, gradasi warna dinamis (**Teal** saat Unduh, **Indigo–Amber** saat Unggah), **Ping ms** (*Idle*, *Unduh*, *Unggah*), live progress upload bertahap, serta 4 indikator **Kelayakan WFC** (*Browsing/Nugas*, *Video Call*, *Streaming*, *Upload File Besar*).
- **Deteksi Koneksi & Provider (ISP) Otomatis**:
  - Cek koneksi **Wi-Fi vs Data Seluler** (`connectivity_plus`) dengan banner peringatan amber saat perangkat memakai Data Seluler agar data laporan tetap akurat.
  - Deteksi otomatis nama **Provider (ISP) & kota** melalui `https://ipinfo.io/json` (fallback aman ke `http://ip-api.com/json`) dengan pembersihan awalan kode ASN (mis. `AS17451 Biznet Networks` → `Biznet Networks`).
  - Menyimpan `isp_name` ke `public.cafe_reports` (hanya saat pengukuran dilakukan melalui **Wi-Fi**) dan menampilkannya sebagai badge **Provider** di halaman Detail Kafe.

---

## Tech Stack
- **Framework**: Flutter & Dart (SDK `^3.11.5`)
- **State Management**: Riverpod (`flutter_riverpod`)
- **Routing**: `go_router` (`StatefulShellRoute`)
- **Backend & Database**: Supabase (PostgreSQL + PostGIS + Auth)
- **Peta & Rute**: `flutter_map`, `latlong2`, OpenStreetMap tiles, FOSSGIS OSRM
- **Lokasi & Jaringan**: `geolocator`, `connectivity_plus`, `http`
- **UI & Utilitas**: `google_fonts`, `intl`, `url_launcher`, `flutter_dotenv`, `flutter_launcher_icons`

---

## Struktur Proyek

```text
loka/
├── assets/
│   ├── icons/                # Ikon launcher & foreground adaptif
│   └── images/               # Logo Loka (Splash Screen)
├── lib/
│   ├── app/                  # Konfigurasi app, router, floating shell, theme & tokens
│   ├── core/                 # Util formatters/geo, konfigurasi .env & widget bersama
│   └── features/
│       ├── auth/             # Login/daftar email & Google OAuth, halaman Profil
│       ├── cafe_detail/      # Detail kafe, galeri foto, telemetri Wi-Fi & badge ISP
│       ├── collections/      # Koleksi spot pribadi, template Semarang & bookmark sheet
│       ├── contribute/       # Speedtest otomatis, LokaSpeedGauge, ISP detector & rating
│       ├── explore/          # Peta interaktif, pin cangkir zoom, filter WFC & daftar kafe
│       ├── routing/          # Rute in-app OSRM & panduan langkah belok
│       └── splash/           # Splash screen Loka
├── supabase/
│   ├── migrations/           # Migrasi SQL berurutan 0001 – 0008
│   └── seed.sql              # Seed 57 spot kafe aktif Kota Semarang
└── test/                     # Unit & widget tests (40 tes termasuk viewport 390×844)
```

---

## Cara Menjalankan Aplikasi

### 1. Siapkan File `.env`
Karena `pubspec.yaml` memuat `.env` sebagai asset Flutter, salin template terlebih dahulu setelah clone:
```powershell
Copy-Item .env.example .env
```
- Kosongkan nilainya jika ingin menjalankan aplikasi dengan **Data Seed lokal** (`MockCafeRepository`).
- Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` (atau `SUPABASE_PUBLISHABLE_KEY`) untuk terhubung ke project Supabase asli.

### 2. Install Dependensi & Jalankan
```bash
flutter pub get
flutter run
```
Untuk menjalankan di browser Chrome:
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
   - `supabase/migrations/0008_add_isp_name_to_reports.sql`
   - `supabase/seed.sql`
3. Pada **Authentication → URL Configuration → Redirect URLs**, daftarkan:
   - `id.loka.loka://login-callback`
4. (Opsional) Pada **Authentication → Providers**, aktifkan **Google** jika ingin memakai Google Sign-In.

---

## Verifikasi & Pengujian

Jalankan analisis statis dan seluruh suite pengujian (`40` tes pada 7 file: `env_config_test.dart`, `location_provider_test.dart`, `route_service_test.dart`, `viewport_390x844_test.dart`, `wfc_filter_test.dart`, `widget_test.dart`, dan `wifi_speedtest_test.dart`):

```bash
flutter analyze
flutter test
```

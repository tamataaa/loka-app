# Loka — Aplikasi Pencari Spot Nongkrong & Work From Cafe (WFC)

**Loka** adalah aplikasi mobile berbasis lokasi untuk mahasiswa, freelancer, dan pekerja remote dalam menemukan kafe serta spot Work From Cafe (WFC) di **Kota Semarang** berdasarkan indikator produktivitas objektif: kecepatan Wi-Fi (Mbps), ketersediaan colokan listrik, tingkat kebisingan, harga menu termurah, jam operasional larut malam / 24 jam, serta fasilitas pendukung seperti **Musholla**, ruang meeting, AC/outdoor, dan parkir.

---

## Status Implementasi

| Tahap | Ruang Lingkup | Status |
| :--- | :--- | :---: |
| **Tahap 1** | Eksplorasi Peta Real-Time, Filter WFC Presisi, Profil Kafe Berbasis Data & Seed 57 Spot Semarang | Selesai |
| **Tahap 2** | Navigasi 5 Tab, Auth Supabase (Email + Google OAuth), Koleksi Spot, Rating & Ulasan, Live GPS & Rute In-App | Selesai |
| **Tahap 3** | Design System & Splash Screen, Floating Navigation Bar, Radial Speed Gauge, Deteksi Koneksi & ISP Otomatis | Selesai |
| **Tahap 4** | Foto Kafe Lokal (38 Aset), Unggah Foto Ulasan (Supabase Storage), ML Kit Klasifikasi Foto On-Device & Speedtest Multi-Stream | Selesai |
| **Tahap 5** | Backend Machine Learning (Python FastAPI + 4 Model `scikit-learn`) & Integrasi Analitik WFC di Flutter | Selesai |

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

### Tahap 4 — Media Kafe, ML Kit On-Device & Speedtest Multi-Stream
- **38 Foto Kafe Lokal** (`assets/images/cafes/`): dilengkapi `CafePhotoResolver` dan widget reusable `CafePhotoView` dengan urutan prioritas aman (`photoUrl` dari Supabase → aset lokal berdasarkan normalisasi slug nama kafe → placeholder rapi) pada Preview Card Jelajah, List View, Koleksi, dan Galeri Detail Kafe.
- **Unggah Foto Ulasan** (Kamera & Galeri): menggunakan `image_picker` dan `permission_handler` (kompresi otomatis `imageQuality: 75`, `maxWidth: 1280`, alur izin & dialog ke pengaturan), diunggah ke bucket Supabase Storage `review-photos` (`0009_review_photos_storage.sql`), serta ditampilkan sebagai thumbnail di **Riwayat Penilaian Saya** dan daftar **Penilaian Pengunjung** di Detail Kafe.
- **Klasifikasi Foto Kafe On-Device (Google ML Kit)**: menggunakan `google_mlkit_image_labeling` melalui `CafePhotoClassifier` (`lib/core/ml/cafe_photo_classifier.dart`) untuk mendeteksi otomatis 4 kategori (*Area Kerja / Interior*, *Makanan & Minuman*, *Area Outdoor*, *Suasana Kafe*), menampilkan badge hasil + chip koreksi manual, catatan amber jika foto kurang relevan, dan menyimpan kolom `photo_category` (`0010_review_photo_category.sql`).
- **Upgrade Engine Wi-Fi Speedtest Multi-Stream Paralel**:
  - **Ping (Latency)**: 5 sampel request ringan ke Cloudflare (`speed.cloudflare.com`), membuang sampel pertama (DNS/TLS) lalu mengambil median 4 sampel sisanya.
  - **Unduh Multi-Stream**: 4 koneksi paralel dengan stopwatch dimulai saat byte pertama diterima, warm-up 1,5 detik, penutupan paksa aman (`forceClose`), serta **fallback otomatis** ke server cadangan (OVH / Hetzner) jika Cloudflare dibatasi jaringan.
  - **Unggah Multi-Stream**: 3 koneksi paralel HTTP POST dengan pembaruan kecepatan real-time ke `LokaSpeedGauge` dan penanganan error aman.

### Tahap 5 — Backend Machine Learning (FastAPI) & Integrasi Flutter
- **Backend Machine Learning Python & FastAPI (`ml_service/`)**: berisi 4 model `scikit-learn` yang dilatih dengan `train_all.py` (mengekstrak 57 kafe Semarang dari `supabase/seed.sql`), disimpan sebagai `.joblib` di `ml_service/models/`, dan dievaluasi di `ml_service/evaluation_report.json`:
  1. **Analisis Sentimen Ulasan (NLP)** — `TfidfVectorizer(ngram_range=(1,2)) + LogisticRegression` (`300` ulasan Bahasa Indonesia; `accuracy = 1.0000`, `f1_macro = 1.0000`) → `POST /ml/sentiment`.
  2. **Prediksi Kelas Kelayakan WFC** — `RandomForestClassifier` (`477` baris; kelas *Ideal Meeting*, *Cocok Nugas*, *Nongkrong Santai*; `accuracy = 0.9896`, `f1_macro = 0.9899`) → `POST /ml/wfc-class`.
  3. **Clustering Karakter Kafe** — `StandardScaler + KMeans(n_clusters=3)` (`237` baris; *Hardcore WFC*, *Meeting & Santai*, *Nongkrong Hemat*; `silhouette_score = 0.4906`) → `POST /ml/cluster`.
  4. **Prediksi Jam Terbaik WFC** — Dual `RandomForestRegressor` (`1.071` baris jam `07:00–23:00`; `predicted_mbps` MAE `1.4491` / R² `0.9956`, `crowd_score` MAE `1.9569` / R² `0.9884`) → `POST /ml/best-time`.
  - Endpoint utilitas: `GET /health`, `GET /ml/metrics`, dan dokumentasi interaktif Swagger di `/docs`.
- **Integrasi Flutter ↔ FastAPI ML**:
  - `LokaMlApiService` (`lib/core/ml/loka_ml_api_service.dart`) dan `EnvConfig.mlServiceUrl` (membaca `ML_SERVICE_URL` dengan kompatibilitas fallback `ML_API_BASE_URL`; default lokal `http://10.0.2.2:8000` di Android Emulator, `http://127.0.0.1:8000` di Web/Desktop, mendukung cloud Render.com dengan timeout 25 detik dan `warmUp()` non-blocking ke `/health`).
  - Kartu **Analitik AI & Jam Terbaik WFC** (`CafeMlInsightsCard`) di halaman Detail Kafe: badge Kelas WFC & Karakter Kafe, pemilih hari (`Sen`–`Min`), 3 jam terbaik, grafik 15 batang per jam (`08:00–22:00`), dan ringkasan Bahasa Indonesia (otomatis tersembunyi jika server offline).
  - Analisis **Sentimen Ulasan Live** (*debounced 600 ms*) di halaman Kontribusi & Rating saat pengguna mengetik ulasan (≥ 10 karakter).

---

## Tech Stack
- **Framework**: Flutter & Dart (SDK `^3.11.5`)
- **State Management**: Riverpod (`flutter_riverpod`)
- **Routing**: `go_router` (`StatefulShellRoute`)
- **Backend & Database**: Supabase (PostgreSQL + PostGIS + Auth)
- **Peta & Rute**: `flutter_map`, `latlong2`, OpenStreetMap tiles, FOSSGIS OSRM
- **Lokasi & Jaringan**: `geolocator`, `connectivity_plus`, `http`
- **Media, Izin & ML On-Device**: `image_picker`, `permission_handler`, `google_mlkit_image_labeling`
- **Backend ML (`ml_service/`)**: Python 3, FastAPI, Uvicorn, Pydantic, `scikit-learn`, NumPy, Pandas, Joblib, `pytest`, `httpx`
- **UI & Utilitas**: `google_fonts`, `intl`, `url_launcher`, `flutter_dotenv`, `flutter_launcher_icons`

---

## Struktur Proyek

```text
loka/
├── assets/
│   ├── icons/                # Ikon launcher & foreground adaptif
│   └── images/
│       ├── cafes/            # 38 foto lokal kafe Semarang (format slug .jpg)
│       └── loka_logo.png     # Logo Loka (Splash Screen)
├── lib/
│   ├── app/                  # Konfigurasi app, router, floating shell, theme & tokens
│   ├── core/
│   │   ├── config/           # EnvConfig (Supabase & ML_SERVICE_URL)
│   │   ├── ml/               # CafePhotoClassifier (ML Kit) & LokaMlApiService (FastAPI)
│   │   └── ...               # Util formatters/geo & widget bersama (CafePhotoView)
│   └── features/
│       ├── auth/             # Login/daftar email & Google OAuth, halaman Profil
│       ├── cafe_detail/      # Detail kafe, galeri foto, telemetri Wi-Fi, badge ISP & ML insights
│       ├── collections/      # Koleksi spot pribadi, template Semarang & bookmark sheet
│       ├── contribute/       # Speedtest multi-stream, LokaSpeedGauge, ISP, foto ulasan & sentimen live
│       ├── explore/          # Peta interaktif, pin cangkir zoom, filter WFC & daftar kafe
│       ├── routing/          # Rute in-app OSRM & panduan langkah belok
│       └── splash/           # Splash screen Loka
├── ml_service/
│   ├── data/                 # Dataset latih CSV (sentimen, WFC class, clustering, jam terbaik)
│   ├── models/               # Artefak model scikit-learn terlatih (.joblib)
│   ├── evaluation_report.json# Laporan metrik evaluasi semua 4 model ML
│   ├── main.py               # Aplikasi FastAPI + CORS + lifespan loader + REST endpoints
│   ├── requirements.txt      # Dependensi Python backend ML
│   ├── schemas.py            # Model request & response Pydantic
│   ├── test_api.py           # Pengujian endpoint FastAPI (8 tes pytest)
│   └── train_all.py          # Script training semua 4 model + evaluasi
├── supabase/
│   ├── migrations/           # Migrasi SQL berurutan 0001 – 0010
│   └── seed.sql              # Seed 57 spot kafe aktif Kota Semarang
└── test/                     # Unit & widget tests (57 tes pada 10 file)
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
- Isi `ML_SERVICE_URL` (mis. `https://loka-ml-service.onrender.com` untuk backend cloud Render, atau `http://<IP-LAN>:8000` untuk perangkat fisik). Jika dikosongkan, Android Emulator memakai `http://10.0.2.2:8000` dan Web/Desktop memakai `http://127.0.0.1:8000`.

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
   - `supabase/migrations/0009_review_photos_storage.sql`
   - `supabase/migrations/0010_review_photo_category.sql`
   - `supabase/seed.sql`
3. Pada **Authentication → URL Configuration → Redirect URLs**, daftarkan:
   - `id.loka.loka://login-callback`
4. (Opsional) Pada **Authentication → Providers**, aktifkan **Google** jika ingin memakai Google Sign-In.

### 4. Menjalankan Backend Machine Learning (`ml_service/`)
Backend ML bersifat opsional untuk menjalankan aplikasi utama (UI analitik AI otomatis disembunyikan bila server offline). Untuk mengaktifkan prediksi kelas WFC, clustering karakter kafe, prediksi jam terbaik, dan sentimen ulasan live:

```powershell
cd ml_service
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt

# (Opsional) Latih ulang 4 model & regenerasi evaluation_report.json
python train_all.py

# Jalankan server FastAPI
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```
Buka dokumentasi interaktif Swagger di `http://localhost:8000/docs` atau cek kesehatan server di `http://localhost:8000/health`.

### 5. Deploy Backend ML ke Cloud (Gratis)
**Opsi A — Hugging Face Spaces (Gratis tanpa kartu kredit & tanpa install Docker lokal):**
1. Buat akun gratis di [Hugging Face](https://huggingface.co), lalu pilih **New Space** (SDK: **Docker**, template: **Blank**, Visibility: **Public**).
2. Buka tab **Files → Add file → Upload files**, lalu unggah 7 file kecil dari `ml_service/` (`Dockerfile`, `.dockerignore`, `README.md`, `requirements.txt`, `main.py`, `schemas.py`, `train_all.py`).
3. Server Hugging Face akan otomatis membangun Docker image, menjalankan `python train_all.py`, dan menyalakan API di port `7860`.
4. Salin URL langsung Space (mis. `https://<username>-loka-ml-service.hf.space`) ke `ML_SERVICE_URL` di `.env` atau `--dart-define=ML_SERVICE_URL=...`.

**Opsi B — Render.com (Free Tier via Blueprint):**
Proyek juga dilengkapi Blueprint [`render.yaml`](render.yaml) (region `singapore`, `rootDir: ml_service`, `PYTHON_VERSION=3.11.9`, health check `/health`):
1. Hubungkan repository GitHub ini di [Render Dashboard](https://dashboard.render.com/) melalui **New → Blueprint**.
2. Render akan otomatis membuat service `loka-ml-service`, memasang dependensi, melatih ulang 4 model (`train_all.py`), dan menjalankan `uvicorn`.
3. Setelah status **Live**, salin URL service (mis. `https://loka-ml-service.onrender.com`) ke `ML_SERVICE_URL` di `.env` atau `--dart-define=ML_SERVICE_URL=...`.

---

## Verifikasi & Pengujian

Jalankan analisis statis dan seluruh suite pengujian Flutter (`57` tes pada 10 file: `cafe_photo_resolver_test.dart`, `env_config_test.dart`, `location_provider_test.dart`, `loka_ml_api_test.dart`, `review_photo_test.dart`, `route_service_test.dart`, `viewport_390x844_test.dart`, `wfc_filter_test.dart`, `widget_test.dart`, dan `wifi_speedtest_test.dart`):

```bash
flutter analyze
flutter test
```

Jalankan pengujian endpoint backend ML FastAPI (`8` tes `pytest` di dalam folder `ml_service/`):

```powershell
cd ml_service
pytest test_api.py -v
```

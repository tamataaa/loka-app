# Loka ML Service

Backend Machine Learning **FastAPI** untuk aplikasi **Loka** (pencari spot Work From Cafe di Kota Semarang). Dikonfigurasi untuk deployment **Vercel Serverless Python** (gratis tanpa kartu kredit) tanpa dependensi `pandas` saat runtime.

## Endpoint
- `GET /` — Info status layanan
- `GET /health` — Health check
- `GET /docs` — Dokumentasi interaktif Swagger UI
- `GET /ml/metrics` — Laporan metrik evaluasi (`evaluation_report.json`)
- `POST /ml/sentiment` — Analisis sentimen ulasan kafe Bahasa Indonesia
- `POST /ml/wfc-class` — Prediksi kelas kelayakan WFC
- `POST /ml/cluster` — Clustering karakter kafe (tunggal & batch)
- `POST /ml/best-time` — Prediksi jam terbaik WFC (08:00–22:00)

## Deploy ke Vercel (Gratis Tanpa Kartu Kredit)
1. Login ke [vercel.com](https://vercel.com) menggunakan akun **GitHub**.
2. Klik **Add New → Project**, lalu import repository **`tamataaa/loka-app`**.
3. Pada bagian **Root Directory**, ubah ke **`ml_service`**.
4. Klik **Deploy** (Vercel otomatis membaca `vercel.json` dan `requirements.txt`).
5. Salin URL produksi (mis. `https://loka-ml-service.vercel.app`) ke `ML_SERVICE_URL` pada file `.env` Flutter.

## Menjalankan Lokal
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
python train_all.py
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

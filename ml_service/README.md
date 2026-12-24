---
title: Loka ML Service
emoji: ☕
colorFrom: green
colorTo: indigo
sdk: docker
app_port: 7860
pinned: false
---

# Loka ML Service

Backend Machine Learning **FastAPI** untuk aplikasi **Loka** (pencari spot Work From Cafe di Kota Semarang). Seluruh 4 model `scikit-learn` dilatih otomatis saat container dibangun (`python train_all.py`).

## Endpoint
- `GET /` — Info status layanan
- `GET /health` — Health check
- `GET /docs` — Dokumentasi interaktif Swagger UI
- `GET /ml/metrics` — Laporan metrik evaluasi (`evaluation_report.json`)
- `POST /ml/sentiment` — Analisis sentimen ulasan kafe Bahasa Indonesia
- `POST /ml/wfc-class` — Prediksi kelas kelayakan WFC
- `POST /ml/cluster` — Clustering karakter kafe (tunggal & batch)
- `POST /ml/best-time` — Prediksi jam terbaik WFC (08:00–22:00)

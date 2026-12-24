"""FastAPI backend serving Loka's 4 trained scikit-learn ML models."""

from __future__ import annotations

import json
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Dict, List, Union

import joblib
import numpy as np
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from schemas import (
    BestTimeRequest,
    BestTimeResponse,
    ClusterBatchResponse,
    ClusterCafeRequest,
    ClusterItemResponse,
    HealthResponse,
    HourlyPrediction,
    MetricsResponse,
    SentimentRequest,
    SentimentResponse,
    WfcClassRequest,
    WfcClassResponse,
)

BASE_DIR = Path(__file__).resolve().parent
MODELS_DIR = BASE_DIR / "models"
REPORT_PATH = BASE_DIR / "evaluation_report.json"

DAY_NAMES = [
    "Senin",
    "Selasa",
    "Rabu",
    "Kamis",
    "Jumat",
    "Sabtu",
    "Minggu",
]

WFC_FEATURES = [
    "download_mbps",
    "upload_mbps",
    "ping_ms",
    "outlet_score",
    "noise_level",
    "rating",
]

CLUSTER_FEATURES = [
    "download_mbps",
    "outlet_score",
    "noise_level",
    "price_level",
    "rating",
]

BEST_TIME_FEATURES = [
    "base_download_mbps",
    "day_of_week",
    "hour",
    "is_weekend",
]


def _ensure_models_loaded(app: FastAPI) -> None:
    """Load pre-trained .joblib artifacts; fall back to in-memory training if needed.

    In serverless environments (such as Vercel Python), container ABI/library
    versions can differ from local `.joblib` binaries, so falling back to
    `train_models_in_memory()` guarantees zero crashes on read-only filesystems.
    """
    if getattr(app.state, "models_loaded", False):
        return

    sentiment_path = MODELS_DIR / "sentiment_pipeline.joblib"
    wfc_path = MODELS_DIR / "wfc_classifier.joblib"
    cluster_path = MODELS_DIR / "cafe_cluster_pipeline.joblib"
    best_time_path = MODELS_DIR / "best_time_regressor.joblib"

    try:
        app.state.sentiment_model = joblib.load(sentiment_path)
        app.state.wfc_model = joblib.load(wfc_path)
        app.state.cluster_bundle = joblib.load(cluster_path)
        app.state.best_time_bundle = joblib.load(best_time_path)
        app.state.evaluation_report = json.loads(
            REPORT_PATH.read_text(encoding="utf-8")
        )
        app.state.models_loaded = True
    except Exception:
        from train_all import train_models_in_memory

        bundle = train_models_in_memory()
        app.state.sentiment_model = bundle["sentiment_model"]
        app.state.wfc_model = bundle["wfc_model"]
        app.state.cluster_bundle = bundle["cluster_bundle"]
        app.state.best_time_bundle = bundle["best_time_bundle"]
        app.state.evaluation_report = bundle["evaluation_report"]
        app.state.models_loaded = True


@asynccontextmanager
async def lifespan(app: FastAPI):
    _ensure_models_loaded(app)
    yield


app = FastAPI(
    title="Loka ML Service",
    description="REST API untuk analisis sentimen, prediksi kelayakan WFC, clustering karakter kafe, dan rekomendasi jam terbaik WFC di Kota Semarang.",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _compute_wfc_score(payload: WfcClassRequest) -> int:
    """Compute a transparent 0-100 productivity score aligned with Loka telemetry."""
    wifi_score = min(payload.download_mbps / 100.0, 1.0) * 35.0
    upload_score = min(payload.upload_mbps / 40.0, 1.0) * 10.0
    ping_penalty = max(0.0, min((payload.ping_ms - 20.0) / 180.0, 1.0)) * 10.0
    outlet_points = (payload.outlet_score / 5.0) * 20.0
    quiet_points = ((6 - payload.noise_level) / 5.0) * 15.0
    rating_points = (payload.rating / 5.0) * 10.0
    raw = wifi_score + upload_score + (10.0 - ping_penalty) + outlet_points + quiet_points + rating_points
    return int(round(max(0.0, min(100.0, raw))))


@app.get("/")
def root() -> Dict[str, str]:
    return {
        "service": "loka-ml-service",
        "status": "ok",
        "health": "/health",
        "docs": "/docs",
    }


@app.get("/health", response_model=HealthResponse)
def health() -> HealthResponse:
    _ensure_models_loaded(app)
    loaded = bool(getattr(app.state, "models_loaded", False))
    return HealthResponse(
        status="ok" if loaded else "degraded",
        service="loka-ml-service",
        models_loaded=loaded,
        available_models=["sentiment", "wfc_class", "cluster", "best_time"],
    )


@app.get("/ml/metrics", response_model=MetricsResponse)
def get_metrics() -> MetricsResponse:
    _ensure_models_loaded(app)
    report = getattr(app.state, "evaluation_report", None)
    if report is None:
        raise HTTPException(status_code=503, detail="Evaluation report belum tersedia.")
    return MetricsResponse(**report)


@app.post("/ml/sentiment", response_model=SentimentResponse)
def predict_sentiment(payload: SentimentRequest) -> SentimentResponse:
    _ensure_models_loaded(app)
    cleaned = payload.text.strip()
    if not cleaned:
        raise HTTPException(status_code=422, detail="Teks ulasan tidak boleh kosong.")

    model = app.state.sentiment_model
    probs = model.predict_proba([cleaned])[0]
    classes = list(model.classes_)
    best_idx = int(probs.argmax())
    return SentimentResponse(
        sentiment=str(classes[best_idx]),
        confidence=round(float(probs[best_idx]), 4),
        probabilities={str(c): round(float(p), 4) for c, p in zip(classes, probs)},
    )


@app.post("/ml/wfc-class", response_model=WfcClassResponse)
def predict_wfc_class(payload: WfcClassRequest) -> WfcClassResponse:
    _ensure_models_loaded(app)
    model = app.state.wfc_model
    features = np.array(
        [
            [
                payload.download_mbps,
                payload.upload_mbps,
                payload.ping_ms,
                payload.outlet_score,
                payload.noise_level,
                payload.rating,
            ]
        ],
        dtype=float,
    )
    probs = model.predict_proba(features)[0]
    classes = list(model.classes_)
    best_idx = int(probs.argmax())

    return WfcClassResponse(
        wfc_class=str(classes[best_idx]),
        confidence=round(float(probs[best_idx]), 4),
        wfc_score=_compute_wfc_score(payload),
        probabilities={str(c): round(float(p), 4) for c, p in zip(classes, probs)},
    )


@app.post(
    "/ml/cluster",
    response_model=Union[ClusterItemResponse, ClusterBatchResponse],
)
def predict_cluster(
    payload: Union[ClusterCafeRequest, List[ClusterCafeRequest]],
) -> Union[ClusterItemResponse, ClusterBatchResponse]:
    _ensure_models_loaded(app)
    bundle = app.state.cluster_bundle
    pipeline = bundle["pipeline"]
    label_map: Dict[int, str] = bundle["cluster_labels"]

    is_batch = isinstance(payload, list)
    items = payload if is_batch else [payload]
    if not items:
        return ClusterBatchResponse(results=[])

    features = np.array(
        [
            [
                item.download_mbps,
                item.outlet_score,
                item.noise_level,
                item.price_level,
                item.rating,
            ]
            for item in items
        ],
        dtype=float,
    )
    cluster_ids = pipeline.predict(features)

    results = [
        ClusterItemResponse(
            name=item.name,
            cluster_id=int(cid),
            cluster_label=label_map.get(int(cid), "Meeting & Santai"),
        )
        for item, cid in zip(items, cluster_ids)
    ]
    if is_batch:
        return ClusterBatchResponse(results=results)
    return results[0]


@app.post("/ml/best-time", response_model=BestTimeResponse)
def predict_best_time(payload: BestTimeRequest) -> BestTimeResponse:
    _ensure_models_loaded(app)
    bundle = app.state.best_time_bundle
    mbps_reg = bundle["mbps_regressor"]
    crowd_reg = bundle["crowd_regressor"]

    is_weekend = 1 if payload.day_of_week >= 5 else 0
    hours = list(range(8, 23))  # 08:00 - 22:00

    features = np.array(
        [
            [payload.base_download_mbps, payload.day_of_week, hour, is_weekend]
            for hour in hours
        ],
        dtype=float,
    )
    pred_mbps = mbps_reg.predict(features)
    pred_crowd = crowd_reg.predict(features)

    hourly_predictions: List[HourlyPrediction] = []
    for hour, mbps, crowd in zip(hours, pred_mbps, pred_crowd):
        hourly_predictions.append(
            HourlyPrediction(
                hour=hour,
                time_label=f"{hour:02d}:00",
                predicted_mbps=round(float(max(1.0, min(payload.base_download_mbps, mbps))), 1),
                crowd_score=round(float(max(0.0, min(100.0, crowd))), 1),
            )
        )

    # Rank hours balancing low crowd (60%) and high predicted Wi-Fi speed (40%)
    best_hours = sorted(
        hourly_predictions,
        key=lambda h: (0.6 * (h.crowd_score / 100.0))
        + (0.4 * (1.0 - (h.predicted_mbps / max(payload.base_download_mbps, 1.0)))),
    )[:3]

    day_name = DAY_NAMES[payload.day_of_week]
    top_labels = ", ".join(h.time_label for h in best_hours)
    avg_best_mbps = sum(h.predicted_mbps for h in best_hours) / len(best_hours)
    avg_best_crowd = sum(h.crowd_score for h in best_hours) / len(best_hours)
    summary = (
        f"Hari {day_name}, waktu terbaik untuk WFC berada di pukul {top_labels} "
        f"dengan estimasi Wi-Fi ~{avg_best_mbps:.1f} Mbps dan tingkat keramaian relatif rendah "
        f"({avg_best_crowd:.0f}/100)."
    )

    return BestTimeResponse(
        day_of_week=payload.day_of_week,
        day_name=day_name,
        is_weekend=bool(is_weekend),
        hourly_predictions=hourly_predictions,
        best_hours=best_hours,
        summary=summary,
    )

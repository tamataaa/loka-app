from __future__ import annotations

from typing import Any, Dict, List, Optional

from pydantic import BaseModel, Field


class HealthResponse(BaseModel):
    status: str
    service: str
    models_loaded: bool
    available_models: List[str]


class SentimentRequest(BaseModel):
    text: str = Field(
        ...,
        min_length=1,
        max_length=2000,
        description="Teks ulasan kafe berbahasa Indonesia.",
        examples=["Wi-Fi kencang banget, colokan banyak, dan kopinya enak buat nugas."],
    )


class SentimentResponse(BaseModel):
    sentiment: str
    confidence: float = Field(..., ge=0.0, le=1.0)
    probabilities: Dict[str, float]


class WfcClassRequest(BaseModel):
    download_mbps: float = Field(..., ge=0.0, le=2000.0)
    upload_mbps: float = Field(..., ge=0.0, le=2000.0)
    ping_ms: float = Field(..., ge=1.0, le=5000.0)
    outlet_score: int = Field(..., ge=1, le=5, description="1=sangat terbatas, 5=sangat banyak")
    noise_level: int = Field(..., ge=1, le=5, description="1=sangat tenang, 5=sangat ramai")
    rating: float = Field(..., ge=1.0, le=5.0)


class WfcClassResponse(BaseModel):
    wfc_class: str
    confidence: float = Field(..., ge=0.0, le=1.0)
    wfc_score: int = Field(..., ge=0, le=100)
    probabilities: Dict[str, float]


class ClusterCafeRequest(BaseModel):
    name: Optional[str] = Field(default=None, max_length=200)
    download_mbps: float = Field(..., ge=0.0, le=2000.0)
    outlet_score: int = Field(..., ge=1, le=5)
    noise_level: int = Field(..., ge=1, le=5)
    price_level: int = Field(..., ge=1, le=3, description="1=hemat, 2=menengah, 3=premium")
    rating: float = Field(..., ge=1.0, le=5.0)


class ClusterItemResponse(BaseModel):
    name: Optional[str] = None
    cluster_id: int = Field(..., ge=0, le=2)
    cluster_label: str


class ClusterBatchResponse(BaseModel):
    results: List[ClusterItemResponse]


class BestTimeRequest(BaseModel):
    base_download_mbps: float = Field(..., gt=0.0, le=2000.0)
    day_of_week: int = Field(..., ge=0, le=6, description="0=Senin .. 6=Minggu")


class HourlyPrediction(BaseModel):
    hour: int = Field(..., ge=0, le=23)
    time_label: str
    predicted_mbps: float = Field(..., ge=0.0)
    crowd_score: float = Field(..., ge=0.0, le=100.0)


class BestTimeResponse(BaseModel):
    day_of_week: int
    day_name: str
    is_weekend: bool
    hourly_predictions: List[HourlyPrediction]
    best_hours: List[HourlyPrediction]
    summary: str


class MetricsResponse(BaseModel):
    generated_at: str
    seed_cafes_extracted: int
    models: Dict[str, Any]

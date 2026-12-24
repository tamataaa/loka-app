from __future__ import annotations

from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from main import app
from train_all import extract_seed_cafes, train_models_in_memory


@pytest.fixture(scope="module")
def client():
    with TestClient(app) as test_client:
        yield test_client


def test_root_and_seed_fallback(client: TestClient) -> None:
    res = client.get("/")
    assert res.status_code == 200
    body = res.json()
    assert body["service"] == "loka-ml-service"
    assert body["health"] == "/health"
    assert extract_seed_cafes(Path("nonexistent_seed_file.sql")) == []


def test_health(client: TestClient) -> None:
    res = client.get("/health")
    assert res.status_code == 200
    body = res.json()
    assert body["status"] == "ok"
    assert body["models_loaded"] is True
    assert set(body["available_models"]) == {
        "sentiment",
        "wfc_class",
        "cluster",
        "best_time",
    }


def test_metrics(client: TestClient) -> None:
    res = client.get("/ml/metrics")
    assert res.status_code == 200
    body = res.json()
    models = body["models"]
    assert "accuracy" in models["sentiment"]["metrics"]
    assert "f1_macro" in models["sentiment"]["metrics"]
    assert "accuracy" in models["wfc_class"]["metrics"]
    assert "f1_macro" in models["wfc_class"]["metrics"]
    assert "silhouette_score" in models["cluster"]["metrics"]
    assert "mae" in models["best_time"]["metrics"]
    assert "r2_score" in models["best_time"]["metrics"]


def test_sentiment_predictions(client: TestClient) -> None:
    samples = [
        ("Wi-Fi kencang banget, colokan banyak, AC dingin, kopi enak sekali!", "Positif"),
        ("Wi-Fi lemot banget, terlalu berisik, colokan rusak dan pelayanan lambat.", "Negatif"),
        ("Tempatnya cukup oke standar saja, harga lumayan wajar.", "Netral"),
    ]
    for text, expected in samples:
        res = client.post("/ml/sentiment", json={"text": text})
        assert res.status_code == 200
        body = res.json()
        assert body["sentiment"] == expected
        assert 0.0 <= body["confidence"] <= 1.0
        assert abs(sum(body["probabilities"].values()) - 1.0) < 0.01


def test_wfc_class_predictions(client: TestClient) -> None:
    meeting_res = client.post(
        "/ml/wfc-class",
        json={
            "download_mbps": 100,
            "upload_mbps": 50,
            "ping_ms": 18,
            "outlet_score": 5,
            "noise_level": 1,
            "rating": 4.8,
        },
    )
    assert meeting_res.status_code == 200
    meeting = meeting_res.json()
    assert meeting["wfc_class"] == "Ideal Meeting"
    assert 0 <= meeting["wfc_score"] <= 100
    assert 0.0 <= meeting["confidence"] <= 1.0
    assert abs(sum(meeting["probabilities"].values()) - 1.0) < 0.01

    casual_res = client.post(
        "/ml/wfc-class",
        json={
            "download_mbps": 14,
            "upload_mbps": 5,
            "ping_ms": 110,
            "outlet_score": 1,
            "noise_level": 5,
            "rating": 3.7,
        },
    )
    assert casual_res.status_code == 200
    casual = casual_res.json()
    assert casual["wfc_class"] == "Nongkrong Santai"
    assert casual["wfc_score"] < meeting["wfc_score"]


def test_cluster_single_and_batch(client: TestClient) -> None:
    valid_labels = {"Hardcore WFC", "Meeting & Santai", "Nongkrong Hemat"}

    single_res = client.post(
        "/ml/cluster",
        json={
            "name": "Arah Coffee Kota Lama",
            "download_mbps": 110,
            "outlet_score": 5,
            "noise_level": 2,
            "price_level": 2,
            "rating": 4.6,
        },
    )
    assert single_res.status_code == 200
    single = single_res.json()
    assert single["name"] == "Arah Coffee Kota Lama"
    assert single["cluster_id"] in {0, 1, 2}
    assert single["cluster_label"] in valid_labels

    batch_res = client.post(
        "/ml/cluster",
        json=[
            {
                "name": "Spot WFC",
                "download_mbps": 105,
                "outlet_score": 5,
                "noise_level": 1,
                "price_level": 2,
                "rating": 4.6,
            },
            {
                "name": "Kafe Hemat",
                "download_mbps": 20,
                "outlet_score": 2,
                "noise_level": 4,
                "price_level": 1,
                "rating": 3.8,
            },
        ],
    )
    assert batch_res.status_code == 200
    batch = batch_res.json()
    assert len(batch["results"]) == 2
    for item in batch["results"]:
        assert item["cluster_id"] in {0, 1, 2}
        assert item["cluster_label"] in valid_labels


def test_best_time_prediction(client: TestClient) -> None:
    res = client.post(
        "/ml/best-time",
        json={"base_download_mbps": 80, "day_of_week": 1},
    )
    assert res.status_code == 200
    body = res.json()
    assert body["day_name"] == "Selasa"
    assert body["is_weekend"] is False
    assert len(body["hourly_predictions"]) == 15  # 08:00 - 22:00
    assert body["hourly_predictions"][0]["time_label"] == "08:00"
    assert body["hourly_predictions"][-1]["time_label"] == "22:00"
    assert len(body["best_hours"]) == 3
    assert "Selasa" in body["summary"]


def test_validation_errors(client: TestClient) -> None:
    assert client.post("/ml/sentiment", json={"text": "   "}).status_code == 422
    assert (
        client.post(
            "/ml/best-time",
            json={"base_download_mbps": 50, "day_of_week": 9},
        ).status_code
        == 422
    )


def test_in_memory_fallback_training() -> None:
    bundle = train_models_in_memory(seed_cafes=[])
    assert set(bundle.keys()) == {
        "sentiment_model",
        "wfc_model",
        "cluster_bundle",
        "best_time_bundle",
        "evaluation_report",
    }
    models = bundle["evaluation_report"]["models"]
    assert models["sentiment"]["metrics"]["accuracy"] >= 0.9
    assert models["wfc_class"]["metrics"]["accuracy"] >= 0.9
    assert models["cluster"]["metrics"]["silhouette_score"] > 0.3
    assert models["best_time"]["metrics"]["r2_score"] >= 0.9

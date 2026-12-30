"""Tests of the service skeleton (issue #26)."""

from fastapi.testclient import TestClient

from app.config import get_settings
from app.main import create_app


def test_health_reports_service_and_database(database):
    with TestClient(create_app()) as client:
        response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "ok"}


def test_cors_allows_only_configured_origins(database, monkeypatch):
    monkeypatch.setenv("CORS_ORIGINS", "https://riwi.example")
    get_settings.cache_clear()

    with TestClient(create_app()) as client:
        allowed = client.get("/health", headers={"Origin": "https://riwi.example"})
        blocked = client.get("/health", headers={"Origin": "https://otro.example"})

    assert allowed.headers["access-control-allow-origin"] == "https://riwi.example"
    assert "access-control-allow-origin" not in blocked.headers

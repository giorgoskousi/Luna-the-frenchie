"""Shared setup: a throwaway database, and no calls to outside services."""

import os
import tempfile
from datetime import timedelta
from pathlib import Path

# These must be set before the app is imported: it reads them once, at import.
_folder = tempfile.mkdtemp(prefix="luna-tests-")
os.environ["DATABASE_URL"] = f"sqlite:///{Path(_folder, 'test.db').as_posix()}"
os.environ["SECRET_KEY"] = "test-only-secret-key-0123456789abcdef"
os.environ["ADMIN_PASSWORD"] = "test-admin-password"
os.environ["ADMIN_USERNAME"] = "admin"  # whatever the developer's .env says
os.environ["SEED_DEMO"] = "0"

import pytest
from fastapi.testclient import TestClient

from backend import bookings, chat, email_service, weather
from backend.database import Base, SessionLocal, engine
from backend.main import app
from backend.users import ensure_admin


@pytest.fixture(autouse=True)
def clean_slate(monkeypatch):
    """Every test starts with an empty database and empty memory."""
    Base.metadata.drop_all(engine)
    Base.metadata.create_all(engine)
    with SessionLocal() as session:
        ensure_admin(session)
    chat._recent.clear()
    weather._forecasts.clear()

    # The developer's own keys in .env must never be used by a test.
    def no_network(*args, **kwargs):
        raise AssertionError("a test tried to call an outside service")

    monkeypatch.setattr(chat, "GEMINI_API_KEY", "test-key")
    monkeypatch.setattr(chat, "ask_gemini", no_network)
    monkeypatch.setattr(email_service, "RESEND_API_KEY", None)
    monkeypatch.setattr(email_service, "urlopen", no_network)
    monkeypatch.setattr(weather, "urlopen", no_network)
    monkeypatch.setattr(weather, "WEATHER_API_KEY", "test-key")


@pytest.fixture
def client():
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture
def user(client):
    """The same client, signed up and logged in."""
    response = client.post(
        "/api/auth/register", json={"username": "Maria", "password": "password123"}
    )
    assert response.status_code == 201
    return client


@pytest.fixture
def working_day():
    day = bookings.now().date() + timedelta(days=7)
    return day + timedelta(days=1) if day.weekday() == bookings.SUNDAY else day


@pytest.fixture
def sunday():
    today = bookings.now().date()
    return today + timedelta(days=(bookings.SUNDAY - today.weekday()) % 7 or 7)

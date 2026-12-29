from backend import chat, users, weather
from backend.database import SessionLocal


def test_login(client):
    client.post("/api/auth/register", json={"username": "Maria", "password": "password123"})
    client.cookies.clear()
    assert client.get("/api/auth/me").json() is None

    wrong = client.post("/api/auth/login", json={"username": "maria", "password": "nope-nope"})
    assert wrong.status_code == 401

    right = client.post("/api/auth/login", json={"username": "maria", "password": "password123"})
    assert right.status_code == 200
    assert client.get("/api/auth/me").json() == {"username": "Maria", "is_admin": False}


def test_booking(user, working_day):
    booking = {"service": "vet", "day": working_day.isoformat(), "hour": 10}

    assert user.post("/api/bookings", json=booking).status_code == 201
    assert [b["hour"] for b in user.get("/api/bookings").json()] == [10]

    taken = user.post("/api/bookings", json=booking)
    assert (taken.status_code, taken.json()["detail"]) == (409, "slot_taken")

    user.cookies.clear()
    assert user.post("/api/bookings", json=booking).status_code == 401


def test_no_booking_on_sunday(user, sunday):
    response = user.post(
        "/api/bookings", json={"service": "grooming", "day": sunday.isoformat(), "hour": 10}
    )
    assert (response.status_code, response.json()["detail"]) == (422, "sunday")
    assert user.get("/api/bookings").json() == []


def test_food_calculator(client):
    dog = {"weight": 10, "age": "adult", "activity": "normal"}
    assert client.post("/api/calculator", json=dog).json() == {
        "calories": 630,
        "food_grams": 180,
        "water_ml": 630,
    }
    assert client.post("/api/calculator", json=dog | {"weight": 0}).status_code == 422


def test_chat_rate_limit(client, monkeypatch):
    monkeypatch.setattr(chat, "ask_gemini", lambda question: "Woof!")
    question = {"question": "Why do cats purr?"}

    for _ in range(chat.RATE_LIMIT):
        assert client.post("/api/chat", json=question).json() == {"answer": "Woof!"}

    blocked = client.post("/api/chat", json=question)
    assert (blocked.status_code, blocked.json()["detail"]) == (429, "rate_limited")
    assert int(blocked.headers["Retry-After"]) > 0


def test_weather_is_cached_and_fails_safely(client, monkeypatch):
    asked = []

    def fake_fetch(query, lang):
        asked.append((query, lang))
        if query == "xqzzv":
            return None
        return {
            "location": {"name": "Athens", "country": "Greece"},
            "current": {"temp_c": 21.5, "is_day": 1, "condition": {"code": 1000, "text": f"sky-{lang}"}},
        }

    monkeypatch.setattr(weather, "fetch", fake_fetch)
    first = client.get("/api/weather", params={"city": "Athens"}).json()
    assert first == {
        "city": {"el": "Αθήνα", "en": "Athens"},
        "country": {"el": "Ελλάδα", "en": "Greece"},
        "description": {"el": "sky-el", "en": "sky-en"},
        "temperature": 21.5,
        "condition": "clear",
        "is_day": True,
    }
    # The Greek name is the same search, so it comes from the cache.
    assert client.get("/api/weather", params={"city": " ΑΘΗΝΑ "}).json() == first
    assert asked == [("Athens, Greece", "en"), ("Athens, Greece", "el")]

    assert client.get("/api/weather", params={"city": "xqzzv"}).status_code == 404
    assert client.get("/api/weather", params={"city": "auto:ip"}).status_code == 404

    for key, (_, found) in weather._forecasts.items():
        weather._forecasts[key] = (float("-inf"), found)

    def unreachable(query, lang):
        raise OSError("no network")

    monkeypatch.setattr(weather, "fetch", unreachable)
    down = client.get("/api/weather", params={"city": "Athens"})
    assert (down.status_code, down.json()["detail"]) == (503, "weather_unavailable")


def test_admin_statistics_and_csv(user, working_day):
    user.post("/api/bookings", json={"service": "vet", "day": working_day.isoformat(), "hour": 9})
    assert user.get("/api/admin/stats").status_code == 403
    assert user.get("/api/admin/bookings.csv").status_code == 403

    user.post("/api/auth/login", json={"username": "admin", "password": "test-admin-password"})
    user.post("/api/space-scores", json={"score": 700})

    assert user.get("/api/admin/stats").json() == {
        "users": 2,
        "bookings": 1,
        "popular_service": {"service": "vet", "bookings": 1},
        "top_score": {"score": 700, "name": "admin", "game": "space"},
    }
    export = user.get("/api/admin/bookings.csv", params={"lang": "en"})
    assert export.headers["content-disposition"].startswith("attachment;")
    lines = export.content.decode("utf-8-sig").splitlines()
    assert lines[0] == "ID,Date,Time,Service,User,Status"
    assert lines[1].endswith(f"{working_day.isoformat()},09:00,Vet,Maria,Upcoming")


def test_frogger_has_its_own_top_10(user):
    saved = user.post("/api/frogger-scores", json={"score": 190})
    assert saved.status_code == 201
    assert saved.json()["rank"] == 1
    assert [s["name"] for s in user.get("/api/frogger-scores").json()] == ["Maria"]
    assert user.get("/api/scores").json() == []
    assert user.get("/api/space-scores").json() == []

    url = f"/api/admin/frogger-scores/{saved.json()['id']}"
    assert user.delete(url).status_code == 403
    user.post("/api/auth/login", json={"username": "admin", "password": "test-admin-password"})
    assert user.get("/api/admin/stats").json()["top_score"]["game"] == "frogger"
    assert user.delete(url).status_code == 204
    assert user.get("/api/frogger-scores").json() == []


def test_no_administrator_without_a_password(client, monkeypatch):
    with SessionLocal() as db:
        db.query(users.User).delete()
        db.commit()
        monkeypatch.setattr(users, "setting", lambda name: None)
        users.ensure_admin(db)
        assert users.find_user(db, "admin") is None

    # The name cannot be taken by a visitor either.
    response = client.post("/api/auth/register", json={"username": "Admin", "password": "password123"})
    assert response.status_code == 409


def test_the_administrator_can_have_another_name(client, monkeypatch):
    monkeypatch.setattr(users, "ADMIN_USERNAME", "Boss")
    with SessionLocal() as db:
        users.ensure_admin(db)
        assert users.find_user(db, "boss").is_admin
        assert not users.find_user(db, "admin").is_admin  # the earlier one


def test_an_ordinary_account_is_never_promoted(client, monkeypatch):
    client.post("/api/auth/register", json={"username": "Boss", "password": "password123"})
    monkeypatch.setattr(users, "ADMIN_USERNAME", "Boss")
    with SessionLocal() as db:
        users.ensure_admin(db)
        assert not users.find_user(db, "boss").is_admin
        assert users.find_user(db, "admin").is_admin


def test_deleting_an_account_erases_its_data(user, working_day):
    user.post("/api/bookings", json={"service": "vet", "day": working_day.isoformat(), "hour": 9})
    dog = {"name": "Rex", "weight": 10, "age": "adult", "activity": "normal"}
    user.put("/api/calculator/profile", json=dog)
    for board in ("scores", "space-scores", "frogger-scores"):
        user.post(f"/api/{board}", json={"score": 100})
    old_session = user.cookies.get("session")

    wrong = user.post("/api/account/delete", json={"password": "not-the-password"})
    assert wrong.status_code == 403
    assert user.post("/api/account/delete", json={"password": "password123"}).status_code == 204
    assert user.get("/api/auth/me").json() is None
    for board in ("scores", "space-scores", "frogger-scores"):
        assert user.get(f"/api/{board}").json() == []

    # The freed name and id go to someone new, whom the old session must not reach.
    user.post("/api/auth/register", json={"username": "Maria", "password": "password123"})
    assert user.get("/api/bookings").json() == []
    assert user.get("/api/calculator/profile").json() == {"dog": None}
    user.cookies.clear()
    user.cookies.set("session", old_session)
    assert user.get("/api/auth/me").json() is None


def test_the_administrator_is_not_deleted(client):
    client.post("/api/auth/login", json={"username": "admin", "password": "test-admin-password"})
    reply = client.post("/api/account/delete", json={"password": "test-admin-password"})
    assert (reply.status_code, reply.json()["detail"]) == (403, "admin_account")


def test_cors_allows_only_our_own_origins(client):
    for origin in ("https://naughtyluna.com", "https://www.naughtyluna.com", "http://127.0.0.1:8000"):
        reply = client.get("/api/health", headers={"Origin": origin})
        assert reply.headers["access-control-allow-origin"] == origin
    other = client.get("/api/health", headers={"Origin": "https://example.com"})
    assert "access-control-allow-origin" not in other.headers

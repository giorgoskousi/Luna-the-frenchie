"""The calendar, and the hourly check that sends what is due."""

from datetime import datetime

import pytest
from sqlalchemy import create_engine, inspect, text

from backend import notifications, reminders
from backend.drop_bookings import drop_bookings
from backend.generate_vapid import vapid_keys

CRON = {"Authorization": "Bearer test-cron_secret"}
DEVICE = {
    "endpoint": "https://fcm.googleapis.com/fcm/send/abc",
    "keys": {"p256dh": "p" * 40, "auth": "a" * 16},
    "lang": "en",
}


@pytest.fixture
def clock(monkeypatch):
    """Sets the time in Greece."""

    def set_time(*args):
        for module in (reminders, notifications):
            monkeypatch.setattr(module, "now", lambda: datetime(*args))

    set_time(2030, 3, 10, 8)
    return set_time


@pytest.fixture
def sent(monkeypatch):
    pushes, mails = [], []
    monkeypatch.setattr(notifications, "send_push", lambda device, message: pushes.append(message) or "sent")
    monkeypatch.setattr(notifications, "send_email", lambda *mail: mails.append(mail) or True)
    monkeypatch.setattr(notifications, "RESEND_API_KEY", "test-key")
    return pushes, mails


def add(client, **changes):
    reminder = {"title": "Dentist", "category": "doctor", "day": "2030-03-10", "hour": 10, "note": "Bring the X-ray"}
    return client.post("/api/reminders", json=reminder | changes)


def run(client):
    return client.post("/api/reminders/run-notifications", headers=CRON).json()["due"]


def test_own_reminders_and_lunas_birthday(user, clock):
    assert add(user).status_code == 201
    mine = user.get("/api/reminders").json()
    assert [(r["title"], r["is_today"], r["builtin"]) for r in mine] == [("Dentist", True, False), ("", False, True)]
    assert (mine[1]["next_day"], mine[1]["hour"], mine[1]["yearly"]) == ("2030-08-14", 10, True)
    assert [r["title"] for r in user.get("/api/reminders/today").json()] == ["Dentist"]
    assert user.delete(f"/api/reminders/{mine[1]['id']}").status_code == 403

    assert add(user, day="2030-03-09").json()["detail"] == "past"
    assert add(user, day="1990-03-09", yearly=True).status_code == 201
    assert add(user, title="  ").status_code == 422

    user.cookies.clear()
    user.post("/api/auth/register", json={"username": "Nikos", "password": "password123"})
    assert [r["builtin"] for r in user.get("/api/reminders").json()] == [True]
    assert user.delete(f"/api/reminders/{mine[0]['id']}").status_code == 404
    assert user.get(f"/api/reminders/{mine[0]['id']}/ics").status_code == 404


def test_calendar_file(user, clock):
    created = add(user, title="Cake; candles, party", note="first\nsecond " + "α" * 100, yearly=True).json()
    reply = user.get(f"/api/reminders/{created['id']}/ics", params={"lang": "en"})
    assert reply.headers["content-type"].startswith("text/calendar")
    assert "DTSTART:20300310T100000\r\n" in reply.text
    assert "RRULE:FREQ=YEARLY" in reply.text
    assert "SUMMARY:Cake\\; candles\\, party" in reply.text
    assert all(len(line.encode()) <= 75 for line in reply.text.split("\r\n"))


def test_the_check_needs_the_secret(client, monkeypatch):
    url = "/api/reminders/run-notifications"
    assert client.post(url).status_code == 401
    assert client.post(url, headers={"Authorization": "Bearer wrong"}).status_code == 401
    assert client.get(url, headers=CRON).status_code == 200
    monkeypatch.setattr(notifications, "CRON_SECRET", None)
    assert client.post(url, headers=CRON).status_code == 503


def test_sent_at_its_hour_and_once_a_year(user, clock, sent):
    pushes, mails = sent
    add(user, yearly=True)
    assert user.post("/api/reminders/subscriptions", json=DEVICE).status_code == 204
    user.put("/api/reminders/email", json={"email": "maria@example.com", "lang": "en"})
    link = mails.pop()[2]
    token = link.split("?confirm=")[1].split('"')[0]

    clock(2030, 3, 10, 9, 59)
    assert run(user) == 0

    # Not confirmed yet: only the notification goes out.
    clock(2030, 3, 10, 10, 0)
    assert run(user) == 1
    assert [(p["title"], p["body"]) for p in pushes] == [("Dentist", "Bring the X-ray")]
    assert mails == []
    assert run(user) == 0

    assert user.post("/api/reminders/email/confirm", json={"token": token}).status_code == 204
    clock(2031, 3, 10, 14)
    assert run(user) == 1
    assert len(pushes) == 2
    assert (mails[0][0], mails[0][1]) == ("maria@example.com", "Reminder: Dentist")


def test_lunas_birthday_reaches_everyone_with_notifications(user, clock, sent):
    pushes, _ = sent
    user.post("/api/reminders/subscriptions", json=DEVICE)
    clock(2030, 8, 14, 10)
    assert run(user) == 2  # Maria's and the administrator's
    assert [p["title"] for p in pushes] == ["Luna's birthday 🎂"]  # the administrator has no device
    assert run(user) == 1  # theirs waits, in case they turn notifications on today


def test_failures_are_tried_again(user, clock, monkeypatch):
    add(user)
    user.post("/api/reminders/subscriptions", json=DEVICE)
    monkeypatch.setattr(notifications, "send_push", lambda device, message: "failed")
    clock(2030, 3, 10, 10)
    assert run(user) == 1
    assert run(user) == 1
    monkeypatch.setattr(notifications, "send_push", lambda device, message: "gone")
    run(user)
    assert user.get("/api/admin/stats").status_code == 403
    with notifications.SessionLocal() as db:
        assert db.query(notifications.PushSubscription).count() == 0


def test_29_february(user, clock):
    clock(2028, 2, 29, 8)
    add(user, day="2028-02-29", yearly=True)
    clock(2029, 2, 28, 8)
    assert len(user.get("/api/reminders/today").json()) == 1


def test_only_real_push_services(user):
    for endpoint in ("http://fcm.googleapis.com/x", "https://127.0.0.1/x", "https://evil.example/x",
                     "https://fcm.googleapis.com.evil.example/x"):
        assert user.post("/api/reminders/subscriptions", json=DEVICE | {"endpoint": endpoint}).status_code == 422


def test_generated_keys_work_with_the_push_library():
    from py_vapid import Vapid

    public, private = vapid_keys()
    assert len(public) == 87 and len(private) == 43
    headers = Vapid.from_string(private).sign({"sub": "mailto:a@example.com", "aud": "https://fcm.googleapis.com"})
    assert public in headers["Authorization"]


def test_the_old_appointments_table_is_dropped():
    engine = create_engine("sqlite://")
    with engine.begin() as connection:
        connection.execute(text("CREATE TABLE bookings (id INTEGER)"))
    drop_bookings(engine)
    drop_bookings(engine)  # every later start
    assert not inspect(engine).has_table("bookings")

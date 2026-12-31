"""The calendar API, and what is left of the old notifications."""

from datetime import datetime

import pytest
from sqlalchemy import create_engine, inspect, text

from backend import reminders
from backend.database import SessionLocal
from backend.drop_bookings import drop_bookings
from backend.old_notifications import forget_old_notifications


@pytest.fixture
def clock(monkeypatch):
    """Sets the time in Greece."""

    def set_time(*args):
        monkeypatch.setattr(reminders, "now", lambda: datetime(*args))

    set_time(2030, 3, 10, 8)
    return set_time


def add(client, **changes):
    reminder = {"title": "Dentist", "category": "doctor", "day": "2030-03-10", "hour": 10, "note": "Bring the X-ray"}
    return client.post("/api/reminders", json=reminder | changes)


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


def test_29_february(user, clock):
    clock(2028, 2, 29, 8)
    add(user, day="2028-02-29", yearly=True)
    clock(2029, 2, 28, 8)
    assert len(user.get("/api/reminders/today").json()) == 1


def test_old_notification_rows_go_with_the_account():
    """A database from before still has these tables; a new one does not."""
    with SessionLocal() as db:
        forget_old_notifications(db, 1)  # no tables, nothing to do
        for table in ("push_subscriptions", "reminder_emails"):
            db.execute(text(f"CREATE TABLE {table} (user_id INTEGER)"))
            db.execute(text(f"INSERT INTO {table} VALUES (1), (2)"))
        forget_old_notifications(db, 1)
        for table in ("push_subscriptions", "reminder_emails"):
            assert db.scalars(text(f"SELECT user_id FROM {table}")).all() == [2]
        db.rollback()


def test_the_old_appointments_table_is_dropped():
    engine = create_engine("sqlite://")
    with engine.begin() as connection:
        connection.execute(text("CREATE TABLE bookings (id INTEGER)"))
    drop_bookings(engine)
    drop_bookings(engine)  # every later start
    assert not inspect(engine).has_table("bookings")

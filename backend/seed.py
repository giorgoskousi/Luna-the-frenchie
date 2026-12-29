"""Demo appointments, so a fresh calendar already shows some taken times."""

import secrets
from datetime import date, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from .bookings import SUNDAY, Booking, Service, now
from .config import setting
from .users import find_user, new_user

# "#" is not allowed at sign-up, so no real person can ever own these bookings.
DEMO_USERNAME = "demo#"

# (working day from tomorrow, service, hour)
DEMO_BOOKINGS = [
    (0, Service.VET, 10),
    (0, Service.GROOMING, 12),
    (0, Service.VET, 14),
    (1, Service.TRAINING, 11),
    (1, Service.DAYCARE, 9),
    (2, Service.GROOMING, 16),
]


def next_working_days(count: int) -> list[date]:
    days = []
    day = now().date()
    while len(days) < count:
        day += timedelta(days=1)
        if day.weekday() != SUNDAY:
            days.append(day)
    return days


def seed_bookings(db: Session) -> None:
    """Adds the demo appointments when there are none at all. SEED_DEMO=0 turns this off."""
    if setting("SEED_DEMO") == "0" or db.scalar(select(Booking.id).limit(1)) is not None:
        return

    user = find_user(db, DEMO_USERNAME)
    if user is None:
        user = new_user(DEMO_USERNAME, secrets.token_urlsafe(32))  # nobody knows it
        db.add(user)
        db.flush()

    days = next_working_days(1 + max(offset for offset, _, _ in DEMO_BOOKINGS))
    db.add_all(
        Booking(user_id=user.id, service=service, day=days[offset], hour=hour)
        for offset, service, hour in DEMO_BOOKINGS
    )
    db.commit()

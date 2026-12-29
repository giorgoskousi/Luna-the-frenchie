"""Administrator only: live numbers from the database, and all bookings as a CSV file.

A downloaded file has to be written on the server, so its Greek and English headings live here.
"""

import csv
import io
from typing import Literal

from fastapi import APIRouter, Depends, Response
from pydantic import BaseModel
from sqlalchemy import func, select

from .bookings import Booking, Service, has_started, now
from .frogger_scores import FroggerScore
from .models import Score
from .space_scores import SpaceScore
from .users import Db, User, require_admin

router = APIRouter(prefix="/api/admin", tags=["analytics"], dependencies=[Depends(require_admin)])

CSV_TEXTS = {
    "el": {
        # Excel with Greek regional settings splits columns on ";", not on ",".
        "delimiter": ";",
        "headings": ["Κωδικός", "Ημερομηνία", "Ώρα", "Υπηρεσία", "Χρήστης", "Κατάσταση"],
        "upcoming": "Προσεχές",
        "past": "Ολοκληρωμένο",
        Service.VET: "Κτηνίατρος",
        Service.GROOMING: "Καλλωπισμός / Μπάνιο",
        Service.TRAINING: "Εκπαίδευση",
        Service.DAYCARE: "Φύλαξη Ημέρας",
    },
    "en": {
        "delimiter": ",",
        "headings": ["ID", "Date", "Time", "Service", "User", "Status"],
        "upcoming": "Upcoming",
        "past": "Past",
        Service.VET: "Vet",
        Service.GROOMING: "Grooming",
        Service.TRAINING: "Dog Training",
        Service.DAYCARE: "Pet Daycare",
    },
}


class PopularService(BaseModel):
    service: Service
    bookings: int


class TopScore(BaseModel):
    score: int
    name: str
    game: Literal["run", "space", "frogger"]


class Stats(BaseModel):
    users: int
    bookings: int
    popular_service: PopularService | None
    top_score: TopScore | None


def safe_cell(value: str) -> str:
    """Stops a spreadsheet from running a value as a formula (usernames come from strangers)."""
    return f"'{value}" if value.startswith(("=", "+", "-", "@")) else value


@router.get("/stats", response_model=Stats)
def stats(db: Db):
    popular = db.execute(
        select(Booking.service, func.count())
        .group_by(Booking.service)
        .order_by(func.count().desc(), Booking.service)  # a tie goes alphabetically
        .limit(1)
    ).first()

    best = None
    for game, table in (("run", Score), ("space", SpaceScore), ("frogger", FroggerScore)):
        row = db.scalar(select(table).order_by(table.score.desc(), table.id).limit(1))
        if row and (best is None or row.score > best["score"]):
            best = {"score": row.score, "name": row.name, "game": game}

    return {
        "users": db.scalar(select(func.count()).select_from(User)),
        "bookings": db.scalar(select(func.count()).select_from(Booking)),
        "popular_service": {"service": popular[0], "bookings": popular[1]} if popular else None,
        "top_score": best,
    }


@router.get("/bookings.csv")
def export_bookings(db: Db, lang: Literal["el", "en"] = "el"):
    text = CSV_TEXTS[lang]
    output = io.StringIO()
    writer = csv.writer(output, delimiter=text["delimiter"])
    writer.writerow(text["headings"])
    query = (
        select(Booking, User.username)
        .join(User, User.id == Booking.user_id)
        .order_by(Booking.day, Booking.hour, Booking.service)
    )
    for booking, username in db.execute(query):
        writer.writerow(
            [
                booking.id,
                booking.day.isoformat(),
                f"{booking.hour:02d}:00",
                text[Service(booking.service)],
                safe_cell(username),
                text["past" if has_started(booking.day, booking.hour) else "upcoming"],
            ]
        )
    filename = f"luna-bookings-{now():%Y-%m-%d}.csv"
    return Response(
        # The byte order mark tells Excel the file is UTF-8, so Greek reads correctly.
        output.getvalue().encode("utf-8-sig"),
        media_type="text/csv; charset=utf-8",
        headers={
            "Content-Disposition": f'attachment; filename="{filename}"',
            "Cache-Control": "no-store",
        },
    )

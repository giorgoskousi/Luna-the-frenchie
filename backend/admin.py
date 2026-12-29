"""Administrator only: see and delete bookings and scores."""

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select

from .bookings import Booking, BookingOut, describe
from .frogger_scores import FroggerScore
from .models import Score
from .space_scores import SpaceScore
from .users import Db, User, require_admin


class AdminBookingOut(BookingOut):
    username: str


router = APIRouter(prefix="/api/admin", tags=["admin"], dependencies=[Depends(require_admin)])


@router.get("/bookings", response_model=list[AdminBookingOut])
def all_bookings(db: Db):
    query = (
        select(Booking, User.username)
        .join(User, User.id == Booking.user_id)
        .order_by(Booking.day, Booking.hour, Booking.service)
    )
    return [describe(booking) | {"username": username} for booking, username in db.execute(query)]


def delete_row(db, model, row_id: int) -> None:
    row = db.get(model, row_id)
    if row is None:
        raise HTTPException(404, "not_found")
    db.delete(row)
    db.commit()


@router.delete("/bookings/{booking_id}", status_code=204)
def delete_booking(booking_id: int, db: Db):
    delete_row(db, Booking, booking_id)


@router.delete("/scores/{score_id}", status_code=204)
def delete_score(score_id: int, db: Db):
    delete_row(db, Score, score_id)


@router.delete("/space-scores/{score_id}", status_code=204)
def delete_space_score(score_id: int, db: Db):
    delete_row(db, SpaceScore, score_id)


@router.delete("/frogger-scores/{score_id}", status_code=204)
def delete_frogger_score(score_id: int, db: Db):
    delete_row(db, FroggerScore, score_id)

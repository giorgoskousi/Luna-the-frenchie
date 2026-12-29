"""Appointments for Luna: the table, the business rules and the API."""

from datetime import date, datetime, timedelta
from enum import StrEnum

from fastapi import APIRouter, BackgroundTasks, HTTPException
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import ForeignKey, String, UniqueConstraint, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Mapped, mapped_column

from .config import TIMEZONE
from .database import Base
from .email_service import EmailAddress, Lang, queue_confirmation
from .users import CurrentUser, Db

HOURS = range(9, 19)  # start times 09:00 to 18:00
SUNDAY = 6
DAYS_AHEAD = 90


class Service(StrEnum):
    VET = "vet"
    GROOMING = "grooming"
    TRAINING = "training"
    DAYCARE = "daycare"


class Booking(Base):
    __tablename__ = "bookings"
    # The database itself refuses a double booking, even for simultaneous requests.
    __table_args__ = (UniqueConstraint("service", "day", "hour"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    service: Mapped[str] = mapped_column(String(20))
    day: Mapped[date]
    hour: Mapped[int]


class BookingIn(BaseModel):
    service: Service
    day: date
    hour: int = Field(strict=True, ge=HOURS.start, le=HOURS.stop - 1)
    # Where to send the confirmation, and in which language. The address is not stored.
    email: EmailAddress | None = None
    lang: Lang = "el"


class BookingOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    service: Service
    day: date
    hour: int
    is_past: bool = False
    email_id: str | None = None  # only for a new booking that has an email


class Slot(BaseModel):
    hour: int
    status: str  # "free", "booked" or "past"


def now() -> datetime:
    """The business's local time, without timezone, to compare with a day and hour."""
    return datetime.now(TIMEZONE).replace(tzinfo=None)


def has_started(day: date, hour: int) -> bool:
    return datetime(day.year, day.month, day.day, hour) <= now()


def check_day(day: date) -> None:
    today = now().date()
    if day < today:
        raise HTTPException(422, "past")
    if day.weekday() == SUNDAY:
        raise HTTPException(422, "sunday")
    if day > today + timedelta(days=DAYS_AHEAD):
        raise HTTPException(422, "too_far")


def describe(booking: Booking) -> dict:
    return {
        "id": booking.id,
        "service": booking.service,
        "day": booking.day,
        "hour": booking.hour,
        "is_past": has_started(booking.day, booking.hour),
    }


router = APIRouter(prefix="/api/bookings", tags=["bookings"])


@router.get("/slots", response_model=list[Slot])
def slots(service: Service, day: date, user: CurrentUser, db: Db):
    check_day(day)
    query = select(Booking.hour).where(Booking.service == service, Booking.day == day)
    taken = set(db.scalars(query))
    return [
        {
            "hour": hour,
            "status": "past" if has_started(day, hour) else "booked" if hour in taken else "free",
        }
        for hour in HOURS
    ]


@router.get("", response_model=list[BookingOut])
def my_bookings(user: CurrentUser, db: Db):
    query = select(Booking).where(Booking.user_id == user.id).order_by(Booking.day, Booking.hour)
    return [describe(booking) for booking in db.scalars(query)]


@router.post("", response_model=BookingOut, status_code=201)
def book(data: BookingIn, user: CurrentUser, db: Db, background: BackgroundTasks):
    check_day(data.day)
    if has_started(data.day, data.hour):
        raise HTTPException(422, "past")

    booking = Booking(user_id=user.id, service=data.service, day=data.day, hour=data.hour)
    db.add(booking)
    try:
        db.commit()
    except IntegrityError:
        raise HTTPException(409, "slot_taken") from None

    result = describe(booking)
    if data.email:
        result["email_id"] = queue_confirmation(
            background, user.id, user.username, data.email,
            data.service, data.day, data.hour, data.lang,
        )
    return result


@router.delete("/{booking_id}", status_code=204)
def cancel(booking_id: int, user: CurrentUser, db: Db):
    booking = db.get(Booking, booking_id)
    # Someone else's booking answers like a missing one.
    if booking is None or booking.user_id != user.id:
        raise HTTPException(404, "not_found")
    if has_started(booking.day, booking.hour):
        raise HTTPException(409, "already_past")
    db.delete(booking)
    db.commit()

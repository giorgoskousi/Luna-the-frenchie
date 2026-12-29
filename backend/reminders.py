"""Personal reminders: the table, the rules, the API and the calendar (.ics) file.

Everybody also has Luna's birthday, a built-in reminder that cannot be deleted. Sending the
notifications is in notifications.py.
"""

from datetime import date, datetime, timedelta, timezone
from enum import StrEnum
from typing import Annotated, Literal

from fastapi import APIRouter, HTTPException, Response
from pydantic import AfterValidator, BaseModel, ConfigDict, Field
from sqlalchemy import ForeignKey, String, Text, func, select
from sqlalchemy.orm import Mapped, Session, mapped_column

from .config import TIMEZONE
from .database import Base
from .users import CurrentUser, Db

TITLE_MAX = 80
NOTE_MAX = 500
PER_USER = 200
LUNA_BIRTHDAY = date(2023, 8, 14)
LUNA_HOUR = 10
# The built-in reminder has no title of its own: the page, the email and the file have theirs.
LUNA_TITLE = {"el": "Γενέθλια της Luna 🎂", "en": "Luna's birthday 🎂"}


class Category(StrEnum):
    BIRTHDAY = "birthday"
    DOCTOR = "doctor"
    PERSONAL = "personal"
    PET = "pet"


class Reminder(Base):
    __tablename__ = "reminders"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    title: Mapped[str] = mapped_column(String(TITLE_MAX))
    category: Mapped[str] = mapped_column(String(10))
    day: Mapped[date]
    hour: Mapped[int]
    note: Mapped[str] = mapped_column(Text, default="")
    yearly: Mapped[bool] = mapped_column(default=False)
    builtin: Mapped[bool] = mapped_column(default=False)
    # The year whose notification has gone out, so it is never sent twice.
    sent_year: Mapped[int | None]


def now() -> datetime:
    """The local time (Europe/Athens by default), without timezone, to compare with a day and hour."""
    return datetime.now(TIMEZONE).replace(tzinfo=None)


def falls_on(reminder: Reminder, day: date) -> bool:
    if not reminder.yearly:
        return reminder.day == day
    if day < reminder.day:
        return False
    month, number = reminder.day.month, reminder.day.day
    if (month, number) == (2, 29) and (day + timedelta(days=1)).month == 3 and day.day == 28:
        return True  # celebrated a day early in other years
    return (day.month, day.day) == (month, number)


def next_day(reminder: Reminder, today: date) -> date:
    """When it next happens; for a one-off that is over, the day it was."""
    if not reminder.yearly or reminder.day >= today:
        return reminder.day
    for offset in range(367):
        day = today + timedelta(days=offset)
        if falls_on(reminder, day):
            return day
    return reminder.day


def add_luna_birthdays(db: Session, user_ids: list[int]) -> None:
    """Gives Luna's birthday to those who do not have it yet."""
    query = select(Reminder.user_id).where(Reminder.builtin, Reminder.user_id.in_(user_ids))
    have = set(db.scalars(query))
    missing = [user_id for user_id in user_ids if user_id not in have]
    if not missing:
        return
    today = now()
    # Added after the hour of this year's party: it starts next year.
    gone = (today.month, today.day) > (LUNA_BIRTHDAY.month, LUNA_BIRTHDAY.day)
    db.add_all(
        Reminder(
            user_id=user_id, title="", category=Category.PET, day=LUNA_BIRTHDAY, hour=LUNA_HOUR,
            yearly=True, builtin=True, sent_year=today.year if gone else None,
        )
        for user_id in missing
    )
    db.commit()


def one_line(value: str) -> str:
    title = " ".join(value.split())
    if not 1 <= len(title) <= TITLE_MAX or not title.isprintable():
        raise ValueError(f"title must be 1-{TITLE_MAX} characters")
    return title


def clean_note(value: str) -> str:
    note = value.replace("\r\n", "\n").strip()
    if not all(c.isprintable() or c == "\n" for c in note):
        raise ValueError("note has characters that cannot be shown")
    return note


class ReminderIn(BaseModel):
    title: Annotated[str, AfterValidator(one_line)]
    category: Category
    day: date
    hour: int = Field(strict=True, ge=0, le=23)
    note: Annotated[str, Field(max_length=NOTE_MAX), AfterValidator(clean_note)] = ""
    yearly: bool = False


class ReminderOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    category: Category
    day: date
    hour: int
    note: str
    yearly: bool
    builtin: bool
    next_day: date
    is_past: bool
    is_today: bool


def describe(reminder: Reminder) -> dict:
    today = now().date()
    fields = ("id", "title", "category", "day", "hour", "note", "yearly", "builtin")
    return {name: getattr(reminder, name) for name in fields} | {
        "next_day": next_day(reminder, today),
        "is_past": not reminder.yearly and reminder.day < today,
        "is_today": falls_on(reminder, today),
    }


def own_reminders(db: Session, user_id: int) -> list[dict]:
    add_luna_birthdays(db, [user_id])
    rows = db.scalars(select(Reminder).where(Reminder.user_id == user_id))
    # Coming ones first, soonest on top; then those that are over.
    return sorted((describe(row) for row in rows), key=lambda r: (r["is_past"], r["next_day"], r["hour"], r["id"]))


def own_reminder(db: Session, user_id: int, reminder_id: int) -> Reminder:
    reminder = db.get(Reminder, reminder_id)
    # Someone else's reminder answers like a missing one.
    if reminder is None or reminder.user_id != user_id:
        raise HTTPException(404, "not_found")
    return reminder


router = APIRouter(prefix="/api/reminders", tags=["reminders"])


@router.get("", response_model=list[ReminderOut])
def list_reminders(user: CurrentUser, db: Db):
    return own_reminders(db, user.id)


@router.get("/today", response_model=list[ReminderOut])
def todays_reminders(user: CurrentUser, db: Db):
    return [reminder for reminder in own_reminders(db, user.id) if reminder["is_today"]]


@router.post("", response_model=ReminderOut, status_code=201)
def create_reminder(data: ReminderIn, user: CurrentUser, db: Db):
    if not 1900 <= data.day.year <= 2100:
        raise HTTPException(422, "bad_date")
    if not data.yearly and data.day < now().date():
        raise HTTPException(422, "past")
    if db.scalar(select(func.count()).where(Reminder.user_id == user.id)) >= PER_USER:
        raise HTTPException(409, "too_many")
    reminder = Reminder(user_id=user.id, **data.model_dump())
    # A yearly date whose hour has passed today starts next year, not at the next check.
    today = now()
    if data.yearly and falls_on(reminder, today.date()) and data.hour < today.hour:
        reminder.sent_year = today.year
    db.add(reminder)
    db.commit()
    return describe(reminder)


@router.delete("/{reminder_id}", status_code=204)
def delete_reminder(reminder_id: int, user: CurrentUser, db: Db):
    reminder = own_reminder(db, user.id, reminder_id)
    if reminder.builtin:
        raise HTTPException(403, "builtin")
    db.delete(reminder)
    db.commit()


# ---------- The calendar file ----------


def escape_text(value: str) -> str:
    return value.replace("\\", "\\\\").replace(";", "\\;").replace(",", "\\,").replace("\n", "\\n")


def fold(line: str) -> str:
    """Lines of a calendar file are at most 75 bytes; longer ones continue after a space."""
    parts, part = [], ""
    for character in line:
        if len((part + character).encode()) > (75 if not parts else 74):
            parts.append(part)
            part = ""
        part += character
    return "\r\n ".join([*parts, part])


def calendar_file(reminder: Reminder, lang: str) -> str:
    title = LUNA_TITLE[lang] if reminder.builtin else reminder.title
    # No time zone: the phone shows this hour on its own clock.
    start = f"{reminder.day:%Y%m%d}T{reminder.hour:02d}0000"
    lines = [
        "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//naughtyluna.com//Reminders//EN",
        "BEGIN:VEVENT",
        f"UID:reminder-{reminder.id}@naughtyluna.com",
        f"DTSTAMP:{datetime.now(timezone.utc):%Y%m%dT%H%M%SZ}",
        f"DTSTART:{start}",
        "DURATION:PT1H",
        *(["RRULE:FREQ=YEARLY"] if reminder.yearly else []),
        f"SUMMARY:{escape_text(title)}",
        *([f"DESCRIPTION:{escape_text(reminder.note)}"] if reminder.note else []),
        "BEGIN:VALARM", "ACTION:DISPLAY", f"DESCRIPTION:{escape_text(title)}", "TRIGGER:PT0M", "END:VALARM",
        "END:VEVENT", "END:VCALENDAR",
    ]
    return "\r\n".join(fold(line) for line in lines) + "\r\n"


@router.get("/{reminder_id}/ics")
def download(reminder_id: int, user: CurrentUser, db: Db, lang: Literal["el", "en"] = "el"):
    reminder = own_reminder(db, user.id, reminder_id)
    return Response(
        calendar_file(reminder, lang),
        media_type="text/calendar; charset=utf-8",
        headers={
            "Content-Disposition": f'attachment; filename="luna-reminder-{reminder.id}.ics"',
            "Cache-Control": "no-store",
        },
    )

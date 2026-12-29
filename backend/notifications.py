"""Sending reminders outside the app: Web Push and email (Resend), and the hourly check.

A notification has to be written on the server, so its Greek and English texts live here.
An email address is used only after its owner has confirmed it, so nobody can make the site
send messages to strangers.
"""

import hmac
import json
import logging
import threading
import time
from collections import deque
from datetime import datetime, timedelta, timezone
from html import escape
from typing import Annotated, Literal
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

import jwt
from fastapi import APIRouter, BackgroundTasks, Header, HTTPException
from pydantic import BaseModel, Field, StringConstraints
from pywebpush import WebPushException, webpush
from sqlalchemy import ForeignKey, String, Text, delete, or_, select, update
from sqlalchemy.orm import Mapped, Session, mapped_column

from .config import (
    CRON_SECRET, EMAIL_FROM, RESEND_API_KEY, SECRET_KEY, SITE_URL,
    VAPID_EMAIL, VAPID_PRIVATE_KEY, VAPID_PUBLIC_KEY,
)
from .database import Base, SessionLocal
from .reminders import LUNA_TITLE, Reminder, add_luna_birthdays, falls_on, now
from .users import CurrentUser, Db, User

RESEND_URL = "https://api.resend.com/emails"
TIMEOUT_SECONDS = 10
DEVICES_PER_USER = 10
EMAILS_PER_DAY = 10  # reminder emails to one account
CONFIRMATIONS_PER_HOUR = 3
# The browsers' push services. The server calls the address a subscription names, so no other.
PUSH_HOSTS = ("fcm.googleapis.com", ".push.services.mozilla.com", ".push.apple.com", ".notify.windows.com")

Lang = Literal["el", "en"]
EmailAddress = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True, max_length=254,
        pattern=r"^([^@\s<>,;\"]+@[^@\s<>,;\"]+\.[^@\s<>,;\".]+)?$",  # empty removes it
    ),
]
TEXTS = {
    "el": {
        "subject": "Υπενθύμιση: {title}",
        "heading": "Γαβ! Έχεις μια υπενθύμιση",
        "footer": "Στάλθηκε από το ημερολόγιο της Luna. Για να σταματήσουν τα email, σβήσε τη διεύθυνση από εκεί.",
        "luna_note": "Σήμερα η Luna έχει γενέθλια! Πέρνα να της ευχηθείς.",
        "confirm_subject": "Επιβεβαίωσε το email σου για τις υπενθυμίσεις",
        "confirm": "Πάτα τον σύνδεσμο για να λαμβάνεις εδώ τις υπενθυμίσεις σου. Αν δεν το ζήτησες εσύ, αγνόησε αυτό το μήνυμα.",
        "confirm_link": "Επιβεβαίωση email",
    },
    "en": {
        "subject": "Reminder: {title}",
        "heading": "Woof! You have a reminder",
        "footer": "Sent by Luna's calendar. To stop these emails, remove your address there.",
        "luna_note": "It's Luna's birthday today! Drop by and wish her well.",
        "confirm_subject": "Confirm your email for reminders",
        "confirm": "Follow the link to receive your reminders here. If you did not ask for this, ignore this message.",
        "confirm_link": "Confirm email",
    },
}

router = APIRouter(prefix="/api/reminders", tags=["notifications"])
logger = logging.getLogger("uvicorn.error")


class PushSubscription(Base):
    __tablename__ = "push_subscriptions"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    endpoint: Mapped[str] = mapped_column(Text, unique=True)
    p256dh: Mapped[str] = mapped_column(String(200))
    auth: Mapped[str] = mapped_column(String(100))
    lang: Mapped[str] = mapped_column(String(2))


class ReminderEmail(Base):
    __tablename__ = "reminder_emails"

    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), primary_key=True)
    email: Mapped[str] = mapped_column(String(254))
    lang: Mapped[str] = mapped_column(String(2))
    confirmed: Mapped[bool] = mapped_column(default=False)


def forget_notifications(db: Session, user_id: int) -> None:
    """For a deleted account."""
    db.execute(delete(PushSubscription).where(PushSubscription.user_id == user_id))
    db.execute(delete(ReminderEmail).where(ReminderEmail.user_id == user_id))


# ---------- Devices ----------


class Keys(BaseModel):
    p256dh: str = Field(min_length=20, max_length=200)
    auth: str = Field(min_length=8, max_length=100)


class SubscriptionIn(BaseModel):
    endpoint: str = Field(max_length=1000)
    keys: Keys
    lang: Lang = "el"


class Endpoint(BaseModel):
    endpoint: str = Field(max_length=1000)


def is_push_service(endpoint: str) -> bool:
    parts = urlsplit(endpoint)
    host = parts.hostname or ""
    return parts.scheme == "https" and any(
        host.endswith(allowed) if allowed.startswith(".") else host == allowed for allowed in PUSH_HOSTS
    )


@router.get("/push-key")
def push_key() -> dict[str, str | None]:
    """The public VAPID key, or null when notifications are not set up."""
    return {"key": VAPID_PUBLIC_KEY if VAPID_PRIVATE_KEY and VAPID_EMAIL else None}


@router.post("/subscriptions", status_code=204)
def subscribe(data: SubscriptionIn, user: CurrentUser, db: Db):
    if not is_push_service(data.endpoint):
        raise HTTPException(422, "unknown_push_service")
    row = db.scalar(select(PushSubscription).where(PushSubscription.endpoint == data.endpoint))
    if row is None:
        row = PushSubscription(endpoint=data.endpoint)
        others = db.scalars(
            select(PushSubscription).where(PushSubscription.user_id == user.id).order_by(PushSubscription.id)
        ).all()
        for old in others[: max(0, len(others) - DEVICES_PER_USER + 1)]:
            db.delete(old)
        db.add(row)
    # A shared device belongs to whoever turned notifications on last.
    row.user_id, row.p256dh, row.auth, row.lang = user.id, data.keys.p256dh, data.keys.auth, data.lang
    db.commit()


@router.post("/subscriptions/remove", status_code=204)
def unsubscribe(data: Endpoint, user: CurrentUser, db: Db):
    db.execute(
        delete(PushSubscription).where(
            PushSubscription.endpoint == data.endpoint, PushSubscription.user_id == user.id
        )
    )
    db.commit()


# ---------- Email ----------


class EmailIn(BaseModel):
    email: EmailAddress
    lang: Lang = "el"


class EmailOut(BaseModel):
    email: str
    confirmed: bool
    available: bool  # whether the site can send email at all


class Token(BaseModel):
    token: str = Field(max_length=1000)


_confirmations: dict[str, deque[float]] = {}
_reminder_mails: dict[int, deque[float]] = {}
_lock = threading.Lock()


def within(times_by_key: dict, key, limit: int, seconds: int) -> bool:
    moment = time.monotonic()
    with _lock:
        times = times_by_key.setdefault(key, deque())
        while times and moment - times[0] >= seconds:
            times.popleft()
        if len(times) >= limit:
            return False
        times.append(moment)
        return True


def send_email(address: str, subject: str, html: str) -> bool:
    """Sends through Resend. Never raises."""
    if not RESEND_API_KEY:
        return False
    request = Request(
        RESEND_URL,
        data=json.dumps({"from": EMAIL_FROM, "to": [address], "subject": subject, "html": html}).encode(),
        headers={
            "Authorization": f"Bearer {RESEND_API_KEY}",
            "Content-Type": "application/json",
            "User-Agent": "luna-portfolio/1.0",  # Resend's firewall rejects Python's default one
        },
    )
    try:
        with urlopen(request, timeout=TIMEOUT_SECONDS):
            return True
    except Exception as error:  # refused, no network, timeout and the like
        detail = getattr(error, "read", lambda: b"")()[:300]
        logger.warning("Email not sent: %r %s", error, detail)
        return False


def page(lang: str, heading: str, body: str) -> str:
    """The frame of an email. Email programs do not read CSS variables, so these repeat theme.css."""
    return f"""<!DOCTYPE html>
<html lang="{lang}">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"></head>
<body style="margin:0;padding:24px 12px;background:#faf7f2;color:#2d3142;font-family:Arial,Helvetica,sans-serif">
<div style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:14px;overflow:hidden">
<div style="padding:24px;background:#ff7a59;text-align:center">
<div style="font-size:36px">&#128062;</div>
<h1 style="margin:8px 0 0;font-size:20px">{heading}</h1>
</div>
<div style="padding:24px 28px">{body}</div>
</div>
</body>
</html>"""


@router.get("/email", response_model=EmailOut)
def read_email(user: CurrentUser, db: Db):
    row = db.get(ReminderEmail, user.id)
    return {
        "email": row.email if row else "",
        "confirmed": bool(row and row.confirmed),
        "available": bool(RESEND_API_KEY),
    }


@router.put("/email", response_model=EmailOut)
def save_email(data: EmailIn, user: CurrentUser, db: Db, background: BackgroundTasks):
    row = db.get(ReminderEmail, user.id)
    if not data.email:
        if row:
            db.delete(row)
            db.commit()
        return read_email(user, db)

    if row is None:
        row = ReminderEmail(user_id=user.id, email="")
        db.add(row)
    if row.email != data.email:
        row.email, row.confirmed = data.email, False
    row.lang = data.lang
    db.commit()

    if not row.confirmed and RESEND_API_KEY:
        for key in (f"user:{user.id}", f"to:{data.email.casefold()}"):
            if not within(_confirmations, key, CONFIRMATIONS_PER_HOUR, 3600):
                raise HTTPException(429, "rate_limited")
        claims = {
            "confirm": data.email,
            "user": user.id,
            "exp": datetime.now(timezone.utc) + timedelta(days=2),
        }
        token = jwt.encode(claims, SECRET_KEY, algorithm="HS256")
        text = TEXTS[data.lang]
        # SITE_URL, never the address of the request: a forged one must not end up in the link.
        link = f"{SITE_URL}/calendar.html?confirm={token}"
        body = f'<p>{text["confirm"]}</p><p><a href="{escape(link)}">{text["confirm_link"]}</a></p>'
        background.add_task(send_email, data.email, text["confirm_subject"], page(data.lang, text["confirm_link"], body))
    return read_email(user, db)


@router.post("/email/confirm", status_code=204)
def confirm_email(data: Token, db: Db):
    try:
        claims = jwt.decode(data.token, SECRET_KEY, algorithms=["HS256"], options={"require": ["confirm", "user", "exp"]})
    except jwt.InvalidTokenError:
        raise HTTPException(422, "bad_token") from None
    row = db.get(ReminderEmail, claims["user"])
    if row is None or row.email != claims["confirm"]:
        raise HTTPException(422, "bad_token")
    row.confirmed = True
    db.commit()


# ---------- The hourly check ----------


def send_push(subscription: PushSubscription, message: dict) -> str:
    """"sent", "gone" (the device no longer accepts them) or "failed". Never raises."""
    try:
        webpush(
            {"endpoint": subscription.endpoint, "keys": {"p256dh": subscription.p256dh, "auth": subscription.auth}},
            json.dumps(message, ensure_ascii=False),
            vapid_private_key=VAPID_PRIVATE_KEY,
            vapid_claims={"sub": f"mailto:{VAPID_EMAIL.removeprefix('mailto:')}"},  # it is changed by the call
            ttl=12 * 3600,
            timeout=TIMEOUT_SECONDS,
        )
        return "sent"
    except WebPushException as error:
        if error.response is not None and error.response.status_code in (404, 410):
            return "gone"
        logger.warning("Push not sent: %s", error)
    except Exception as error:  # a broken key, no network and the like
        logger.warning("Push not sent: %r", error)
    return "failed"


def texts_of(reminder: Reminder, lang: str) -> tuple[str, str]:
    if reminder.builtin:
        return LUNA_TITLE[lang], TEXTS[lang]["luna_note"]
    return reminder.title, reminder.note


def notify(db: Session, reminder: Reminder) -> None:
    """Sends one due reminder to every channel its owner has, once a year at most."""
    devices = []
    if VAPID_PRIVATE_KEY and VAPID_EMAIL:
        devices = db.scalars(select(PushSubscription).where(PushSubscription.user_id == reminder.user_id)).all()
    email = db.get(ReminderEmail, reminder.user_id)
    if email and not (email.confirmed and RESEND_API_KEY):
        email = None
    if not devices and not email:
        return  # not marked: it still goes out if notifications are turned on later today

    # Marked before sending, in one statement, so two checks at once cannot both send it.
    year = now().year
    claimed = db.execute(
        update(Reminder)
        .where(Reminder.id == reminder.id, or_(Reminder.sent_year.is_(None), Reminder.sent_year != year))
        .values(sent_year=year)
    )
    db.commit()
    if claimed.rowcount != 1:
        return

    delivered = failed = 0
    for device in devices:
        title, note = texts_of(reminder, device.lang)
        result = send_push(device, {"title": title, "body": note, "url": "/calendar.html", "tag": f"reminder-{reminder.id}"})
        delivered += result == "sent"
        failed += result == "failed"
        if result == "gone":
            db.delete(device)
    if email and within(_reminder_mails, reminder.user_id, EMAILS_PER_DAY, 86400):
        title, note = texts_of(reminder, email.lang)
        text = TEXTS[email.lang]
        body = (
            f'<p style="font-size:18px;font-weight:bold">{escape(title)}</p>'
            f'<p style="white-space:pre-line">{escape(note)}</p>'
            f'<p style="font-size:12px;color:#62667a">{text["footer"]}</p>'
        )
        sent = send_email(email.email, text["subject"].format(title=title), page(email.lang, text["heading"], body))
        delivered += sent
        failed += not sent
    if failed and not delivered:
        reminder.sent_year = None  # nothing arrived: the next check tries again
    db.commit()


def due_reminders(db: Session) -> list[int]:
    """Today's reminders whose hour has come and that have not gone out this year."""
    moment = now()
    query = select(Reminder).where(
        Reminder.hour <= moment.hour,
        or_(Reminder.sent_year.is_(None), Reminder.sent_year != moment.year),
        or_(Reminder.yearly, Reminder.day == moment.date()),
    )
    return [reminder.id for reminder in db.scalars(query) if falls_on(reminder, moment.date())]


def send_all(reminder_ids: list[int]) -> None:
    with SessionLocal() as db:
        for reminder_id in reminder_ids:
            reminder = db.get(Reminder, reminder_id)
            if reminder is None:
                continue
            try:
                notify(db, reminder)
            except Exception:  # one broken reminder must not stop the others
                logger.exception("Reminder %s was not sent", reminder_id)
                db.rollback()


@router.api_route("/run-notifications", methods=["GET", "POST"])
def run_notifications(db: Db, background: BackgroundTasks, authorization: Annotated[str, Header()] = ""):
    """Called every hour by an outside scheduler, with "Authorization: Bearer <CRON_SECRET>"."""
    if not CRON_SECRET:
        raise HTTPException(503, "cron_not_configured")
    if not hmac.compare_digest(authorization.encode(), f"Bearer {CRON_SECRET}".encode()):
        raise HTTPException(401, "bad_secret")
    add_luna_birthdays(db, list(db.scalars(select(User.id))))
    due = due_reminders(db)
    # Answered at once, since schedulers give up on slow requests; the sending follows.
    background.add_task(send_all, due)
    return {"due": len(due)}

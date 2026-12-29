"""Appointment confirmation emails, sent in the background through the Resend API.

An email has to be written on the server, so its Greek and English texts live here. The
preview the page shows when an email could not be delivered is that same email.
Email programs do not read CSS variables, so the colours repeat those of theme.css.
"""

import json
import logging
import secrets
import threading
import time
from collections import deque
from datetime import date
from html import escape
from typing import Annotated, Literal
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from fastapi import APIRouter, BackgroundTasks, HTTPException
from pydantic import BaseModel, StringConstraints

from .config import EMAIL_FROM, RESEND_API_KEY
from .users import CurrentUser

RESEND_URL = "https://api.resend.com/emails"
TIMEOUT_SECONDS = 10
# Anyone with an account can type any address, so one account cannot send endlessly.
RATE_LIMIT = 5  # emails ...
RATE_WINDOW = 3600  # ... per this many seconds
KEPT_RESULTS = 500

EmailAddress = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True,
        max_length=254,
        pattern=r"^[^@\s<>,;\"]+@[^@\s<>,;\"]+\.[^@\s<>,;\".]+$",
    ),
]
Lang = Literal["el", "en"]

TEXTS = {
    "el": {
        "subject": "Επιβεβαίωση ραντεβού: {service}, {day} στις {hour}",
        "title": "Το ραντεβού κλείστηκε!",
        "hello": "Γεια σου {name},",
        "intro": "σου κράτησα θέση. Αυτά είναι τα στοιχεία:",
        "service": "Υπηρεσία",
        "day": "Ημερομηνία",
        "hour": "Ώρα",
        "from_luna": "Μήνυμα από τη Luna",
        "footer": "Για ακύρωση, μπες στη σελίδα «Τα ραντεβού μου».",
    },
    "en": {
        "subject": "Appointment confirmed: {service}, {day} at {hour}",
        "title": "Your appointment is booked!",
        "hello": "Hi {name},",
        "intro": "I saved you a spot. Here are the details:",
        "service": "Service",
        "day": "Date",
        "hour": "Time",
        "from_luna": "A message from Luna",
        "footer": "To cancel, visit the “My appointments” page.",
    },
}
# Service name and Luna's message, per service.
SERVICES = {
    "vet": {
        "el": ("Κτηνίατρος", "Γαβ! Μη φοβάσαι τον γιατρό, έχει πάντα λιχουδιές!"),
        "en": ("Vet", "Woof! Don't be scared of the vet, there are always treats!"),
    },
    "grooming": {
        "el": ("Καλλωπισμός / Μπάνιο", "Γαβ! Ετοιμάσου να μοσχοβολάς. Εγώ θα κρύψω την πετσέτα!"),
        "en": ("Grooming", "Woof! Get ready to smell amazing. I'll hide the towel!"),
    },
    "training": {
        "el": ("Εκπαίδευση", "Γαβ! Φέρε καλή διάθεση και πολλές λιχουδιές!"),
        "en": ("Dog Training", "Woof! Bring a good mood and lots of treats!"),
    },
    "daycare": {
        "el": ("Φύλαξη Ημέρας", "Γαβ! Θα παίξουμε μπάλα όλη μέρα!"),
        "en": ("Pet Daycare", "Woof! We'll play ball all day long!"),
    },
}
WEEKDAYS = {
    "el": "Δευτέρα Τρίτη Τετάρτη Πέμπτη Παρασκευή Σάββατο Κυριακή".split(),
    "en": "Monday Tuesday Wednesday Thursday Friday Saturday Sunday".split(),
}
MONTHS = {
    "el": "Ιανουαρίου Φεβρουαρίου Μαρτίου Απριλίου Μαΐου Ιουνίου "
    "Ιουλίου Αυγούστου Σεπτεμβρίου Οκτωβρίου Νοεμβρίου Δεκεμβρίου".split(),
    "en": "January February March April May June "
    "July August September October November December".split(),
}

router = APIRouter(prefix="/api/email", tags=["email"])
logger = logging.getLogger("uvicorn.error")


class Confirmation(BaseModel):
    status: Literal["sending", "sent", "preview"]
    # Why it is only a preview.
    reason: Literal["restricted", "not_configured", "limit", "failed"] | None = None
    subject: str
    html: str


# Kept in memory, only so the page can ask what happened to the email it just caused.
_results: dict[str, tuple[int, Confirmation]] = {}
_sent: dict[int, deque[float]] = {}
_lock = threading.Lock()


def compose(name: str, service: str, day: date, hour: int, lang: Lang) -> tuple[str, str]:
    """Subject and HTML of a confirmation."""
    text = TEXTS[lang]
    service_name, message = SERVICES[service][lang]
    day_text = f"{WEEKDAYS[lang][day.weekday()]} {day.day} {MONTHS[lang][day.month - 1]} {day.year}"
    hour_text = f"{hour:02d}:00"
    subject = text["subject"].format(service=service_name, day=day_text, hour=hour_text)
    rows = "".join(
        f'<tr><td style="padding:10px 0;color:#62667a;border-bottom:1px solid #e9e1d6">{text[key]}</td>'
        f'<td style="padding:10px 0;text-align:right;font-weight:bold;border-bottom:1px solid #e9e1d6">'
        f"{value}</td></tr>"
        for key, value in (("service", service_name), ("day", day_text), ("hour", hour_text))
    )
    html = f"""<!DOCTYPE html>
<html lang="{lang}">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"></head>
<body style="margin:0;padding:24px 12px;background:#faf7f2;color:#2d3142;font-family:Arial,Helvetica,sans-serif">
<table role="presentation" width="100%" style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:14px;border-collapse:separate;overflow:hidden">
<tr><td style="padding:28px;background:#ff7a59;text-align:center">
<div style="font-size:36px">&#128062;</div>
<h1 style="margin:8px 0 0;font-size:22px">{text["title"]}</h1>
</td></tr>
<tr><td style="padding:24px 28px">
<p style="margin:0 0 8px">{text["hello"].format(name=escape(name))}</p>
<p style="margin:0 0 12px">{text["intro"]}</p>
<table role="presentation" width="100%" style="border-collapse:collapse">{rows}</table>
<div style="margin-top:20px;padding:16px;background:#e8f5e9;border-radius:14px">
<div style="font-size:12px;color:#62667a">{text["from_luna"]}</div>
<p style="margin:6px 0 0">{message}</p>
</div>
<p style="margin:20px 0 0;font-size:12px;color:#62667a">{text["footer"]}</p>
</td></tr>
</table>
</body>
</html>"""
    return subject, html


def deliver(address: str, subject: str, html: str) -> tuple[str, str | None]:
    """Sends through Resend. Returns (status, reason) and never raises."""
    request = Request(
        RESEND_URL,
        data=json.dumps(
            {"from": EMAIL_FROM, "to": [address], "subject": subject, "html": html}
        ).encode(),
        headers={
            "Authorization": f"Bearer {RESEND_API_KEY}",
            "Content-Type": "application/json",
            # Resend's firewall rejects Python's default one.
            "User-Agent": "luna-portfolio/1.0",
        },
    )
    try:
        with urlopen(request, timeout=TIMEOUT_SECONDS):
            return "sent", None
    except HTTPError as error:
        try:
            detail = error.read().decode(errors="replace")[:300]
        except Exception:  # the connection dropped while reading the reason
            detail = ""
        logger.warning("Resend refused the email (%s): %s", error.code, detail)
        # Without a verified domain, Resend only delivers to the account owner.
        restricted = "testing emails" in detail or "verify a domain" in detail
        return "preview", "restricted" if restricted else "failed"
    except Exception as error:  # no network, timeout and the like
        logger.warning("Email not sent: %r", error)
        return "preview", "failed"


def _send_and_record(email_id: str, address: str) -> None:
    if email_id not in _results:  # pushed out by newer ones before its turn
        return
    user_id, result = _results[email_id]
    status, reason = deliver(address, result.subject, result.html)
    _results[email_id] = (user_id, result.model_copy(update={"status": status, "reason": reason}))


def _within_limit(user_id: int) -> bool:
    now = time.monotonic()
    times = _sent.setdefault(user_id, deque())
    while times and now - times[0] >= RATE_WINDOW:
        times.popleft()
    if len(times) >= RATE_LIMIT:
        return False
    times.append(now)
    return True


def queue_confirmation(
    background: BackgroundTasks,
    user_id: int,
    name: str,
    address: str,
    service: str,
    day: date,
    hour: int,
    lang: Lang,
) -> str:
    """Prepares the email of a new booking. Returns the id the page asks about."""
    subject, html = compose(name, service, day, hour, lang)
    with _lock:
        if not RESEND_API_KEY:
            status, reason = "preview", "not_configured"
        elif not _within_limit(user_id):
            status, reason = "preview", "limit"
        else:
            status, reason = "sending", None
        email_id = secrets.token_urlsafe(16)
        _results[email_id] = (
            user_id,
            Confirmation(status=status, reason=reason, subject=subject, html=html),
        )
        while len(_results) > KEPT_RESULTS:
            del _results[next(iter(_results))]  # the oldest
    if status == "sending":
        background.add_task(_send_and_record, email_id, address)
    return email_id


@router.get("/{email_id}", response_model=Confirmation)
def confirmation_status(email_id: str, user: CurrentUser):
    owner, result = _results.get(email_id, (None, None))
    if owner != user.id:
        raise HTTPException(404, "not_found")
    return result


def forget_user(user_id: int) -> None:
    """For a deleted account: drops the emails kept in memory, which hold the username."""
    with _lock:
        for email_id in [key for key, (owner, _) in _results.items() if owner == user_id]:
            del _results[email_id]
        _sent.pop(user_id, None)

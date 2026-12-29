"""Settings from environment variables, falling back to the .env file in the project root."""

import os
import secrets
from pathlib import Path
from zoneinfo import ZoneInfo

ENV_FILE = Path(__file__).resolve().parent.parent / ".env"


def _read_env_file() -> dict[str, str]:
    if not ENV_FILE.exists():
        return {}
    values = {}
    for line in ENV_FILE.read_text(encoding="utf-8-sig").splitlines():
        key, separator, value = line.strip().partition("=")
        if separator and not key.startswith("#"):
            values[key.strip()] = value.strip().strip("\"'")
    return values


def setting(name: str) -> str | None:
    return os.getenv(name) or _read_env_file().get(name) or None


def _secret_key() -> str:
    key = setting("SECRET_KEY")
    if key is None:
        # First run: create one and keep it, so logins survive a restart.
        key = secrets.token_hex(32)
        with ENV_FILE.open("a", encoding="utf-8") as file:
            file.write(f"\nSECRET_KEY={key}\n")
    return key


SECRET_KEY = _secret_key()
TIMEZONE = ZoneInfo(setting("TIMEZONE") or "Europe/Athens")
# Without a key the "Ask Luna" chat is off; the rest of the site works.
GEMINI_API_KEY = setting("GEMINI_API_KEY")
GEMINI_MODEL = setting("GEMINI_MODEL") or "gemini-3.5-flash-lite"
# Without a key the weather panel answers that it is unavailable.
WEATHER_API_KEY = setting("WEATHER_API_KEY")
# Without a key no reminder emails are sent.
RESEND_API_KEY = setting("RESEND_API_KEY")
EMAIL_FROM = setting("EMAIL_FROM") or "Luna <onboarding@resend.dev>"
# The public address of the site, for the links in emails.
SITE_URL = (setting("SITE_URL") or "https://naughtyluna.com").rstrip("/")
# Keys of the push notifications (python -m backend.generate_vapid) and a contact address.
VAPID_PUBLIC_KEY = setting("VAPID_PUBLIC_KEY")
VAPID_PRIVATE_KEY = setting("VAPID_PRIVATE_KEY")
VAPID_EMAIL = setting("VAPID_EMAIL")
# The secret of the hourly check, /api/reminders/run-notifications.
CRON_SECRET = setting("CRON_SECRET")

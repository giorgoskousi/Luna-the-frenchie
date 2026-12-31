"""The email and push notifications are gone, but an older database still has their two tables,
with addresses and devices in them. They are deleted here together with their owner's account."""

from sqlalchemy import inspect, text
from sqlalchemy.orm import Session

TABLES = ("push_subscriptions", "reminder_emails")


def forget_old_notifications(db: Session, user_id: int) -> None:
    existing = set(inspect(db.connection()).get_table_names())
    for table in TABLES:
        if table in existing:
            db.execute(text(f"DELETE FROM {table} WHERE user_id = :user"), {"user": user_id})

"""Deleting one's own account, with everything that is kept about it."""

from fastapi import APIRouter, HTTPException, Response
from pydantic import BaseModel, Field
from sqlalchemy import delete, inspect, select, text

from .calculator import DogProfile
from .chat import forget_user as forget_chat
from .frogger_scores import FroggerScore
from .models import Score
from .notifications import forget_notifications
from .reminders import Reminder
from .space_scores import SpaceScore
from .users import COOKIE_NAME, CurrentUser, Db, password_matches

router = APIRouter(prefix="/api/account", tags=["account"])


class Confirmation(BaseModel):
    # Asked again, so that someone at an unlocked screen cannot delete the account.
    password: str = Field(max_length=128)


@router.post("/delete", status_code=204)
def delete_account(data: Confirmation, user: CurrentUser, db: Db, response: Response):
    if user.is_admin:
        raise HTTPException(403, "admin_account")  # it is managed through the settings
    if not password_matches(user, data.password):
        raise HTTPException(403, "bad_password")

    db.execute(delete(Reminder).where(Reminder.user_id == user.id))
    forget_notifications(db, user.id)
    # Appointments made before the calendar replaced them may still be in an older database.
    if inspect(db.connection()).has_table("bookings"):
        db.execute(text("DELETE FROM bookings WHERE user_id = :id"), {"id": user.id})
    db.execute(delete(DogProfile).where(DogProfile.user_id == user.id))
    # Leaderboards hold only the name. Compared here: SQLite cannot lower-case Greek.
    for table in (Score, SpaceScore, FroggerScore):
        for row in db.scalars(select(table)):
            if row.name.casefold() == user.username_key:
                db.delete(row)
    db.flush()  # everything that points at the user goes first
    user_id = user.id
    db.delete(user)
    db.commit()

    forget_chat(user_id)
    response.delete_cookie(COOKIE_NAME)

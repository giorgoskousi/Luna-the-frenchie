"""Administrator only: live numbers from the database. Counts, never what a reminder says."""

from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel
from sqlalchemy import func, select

from .catch_scores import CatchScore
from .frogger_scores import FroggerScore
from .memory_scores import MemoryScore
from .models import Score
from .notifications import PushSubscription
from .reminders import Category, Reminder
from .space_scores import SpaceScore
from .users import Db, User, require_admin

router = APIRouter(prefix="/api/admin", tags=["analytics"], dependencies=[Depends(require_admin)])


class PopularCategory(BaseModel):
    category: Category
    reminders: int


class TopScore(BaseModel):
    score: int
    name: str
    game: Literal["run", "space", "frogger", "catch", "memory"]


class Stats(BaseModel):
    users: int
    reminders: int
    devices: int
    popular_category: PopularCategory | None
    top_score: TopScore | None


@router.get("/stats", response_model=Stats)
def stats(db: Db):
    own = ~Reminder.builtin  # Luna's birthday, which everyone has, is not counted
    popular = db.execute(
        select(Reminder.category, func.count())
        .where(own)
        .group_by(Reminder.category)
        .order_by(func.count().desc(), Reminder.category)  # a tie goes alphabetically
        .limit(1)
    ).first()

    best = None
    for game, table in (("run", Score), ("space", SpaceScore), ("frogger", FroggerScore),
                        ("catch", CatchScore), ("memory", MemoryScore)):
        row = db.scalar(select(table).order_by(table.score.desc(), table.id).limit(1))
        if row and (best is None or row.score > best["score"]):
            best = {"score": row.score, "name": row.name, "game": game}

    return {
        "users": db.scalar(select(func.count()).select_from(User)),
        "reminders": db.scalar(select(func.count()).select_from(Reminder).where(own)),
        "devices": db.scalar(select(func.count()).select_from(PushSubscription)),
        "popular_category": {"category": popular[0], "reminders": popular[1]} if popular else None,
        "top_score": best,
    }

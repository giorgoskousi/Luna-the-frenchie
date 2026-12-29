"""The Top 10 of Luna Frogger: the same rules as scores.py, in a table of its own.

Names are handled alike: logged-in players are saved under their username, guests give a
name that does not belong to a registered user.
"""

from datetime import datetime, timezone

from fastapi import APIRouter, HTTPException, status
from sqlalchemy import DateTime, String, func, select
from sqlalchemy.orm import Mapped, Session, mapped_column

from .database import Base
from .scores import TOP_SIZE, SavedScore, ScoreIn, ScoreOut
from .users import Db, OptionalUser, find_user

router = APIRouter(prefix="/api/frogger-scores", tags=["frogger scores"])


class FroggerScore(Base):
    __tablename__ = "frogger_scores"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(12))
    score: Mapped[int] = mapped_column(index=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc)
    )


def top_scores(db: Session) -> list[FroggerScore]:
    # On a tie, whoever got there first ranks higher.
    query = select(FroggerScore).order_by(FroggerScore.score.desc(), FroggerScore.id).limit(TOP_SIZE)
    return list(db.scalars(query))


@router.get("", response_model=list[ScoreOut])
def list_scores(db: Db):
    return top_scores(db)


@router.post("", response_model=SavedScore, status_code=status.HTTP_201_CREATED)
def save_score(entry: ScoreIn, user: OptionalUser, db: Db):
    if user:
        name = user.username
    elif entry.name is None:
        raise HTTPException(422, "name_required")
    elif find_user(db, entry.name):
        raise HTTPException(409, "name_registered")
    else:
        name = entry.name

    ahead = db.scalar(select(func.count()).where(FroggerScore.score >= entry.score))
    if ahead >= TOP_SIZE:
        raise HTTPException(status.HTTP_409_CONFLICT, "not_top_10")

    row = FroggerScore(name=name, score=entry.score)
    db.add(row)
    db.commit()
    return {"id": row.id, "rank": ahead + 1, "scores": top_scores(db)}

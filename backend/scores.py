import re
import unicodedata
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import AfterValidator, BaseModel, ConfigDict, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .database import get_db
from .models import Score
from .users import OptionalUser, find_user

TOP_SIZE = 10
NAME_MIN = 3
NAME_MAX = 12
# At top speed the game gives roughly 30 points per second, so this is about half an hour
# of flawless play. Raise it if the scoring in mobile-app/scripts/game_run_luna.gd becomes more generous.
MAX_SCORE = 50_000

router = APIRouter(prefix="/api/scores", tags=["scores"])
Db = Annotated[Session, Depends(get_db)]


def clean_name(value: str) -> str:
    name = " ".join(unicodedata.normalize("NFC", value).split())
    if not NAME_MIN <= len(name) <= NAME_MAX:
        raise ValueError(f"name must be {NAME_MIN}-{NAME_MAX} characters")
    # \w covers Greek and Latin letters, digits and underscore.
    if not re.fullmatch(r"[\w .\-]+", name) or not any(c.isalnum() for c in name):
        raise ValueError("name may only contain letters, digits, spaces and . _ -")
    return name


class ScoreIn(BaseModel):
    # Guests send a name; for logged-in players it is ignored.
    name: Annotated[str, AfterValidator(clean_name)] | None = None
    score: Annotated[int, Field(strict=True, gt=0, le=MAX_SCORE)]


class ScoreOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    score: int


class SavedScore(BaseModel):
    id: int
    rank: int
    scores: list[ScoreOut]


def top_scores(db: Session) -> list[Score]:
    # On a tie, whoever got there first ranks higher.
    query = select(Score).order_by(Score.score.desc(), Score.id).limit(TOP_SIZE)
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

    ahead = db.scalar(select(func.count()).where(Score.score >= entry.score))
    if ahead >= TOP_SIZE:
        raise HTTPException(status.HTTP_409_CONFLICT, "not_top_10")

    row = Score(name=name, score=entry.score)
    db.add(row)
    db.commit()
    return {"id": row.id, "rank": ahead + 1, "scores": top_scores(db)}

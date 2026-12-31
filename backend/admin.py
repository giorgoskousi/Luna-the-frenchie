"""Administrator only: delete scores. Users' reminders are private and are not shown."""

from fastapi import APIRouter, Depends, HTTPException

from .catch_scores import CatchScore
from .frogger_scores import FroggerScore
from .memory_scores import MemoryScore
from .models import Score
from .space_scores import SpaceScore
from .users import Db, require_admin


router = APIRouter(prefix="/api/admin", tags=["admin"], dependencies=[Depends(require_admin)])


def delete_row(db, model, row_id: int) -> None:
    row = db.get(model, row_id)
    if row is None:
        raise HTTPException(404, "not_found")
    db.delete(row)
    db.commit()


@router.delete("/scores/{score_id}", status_code=204)
def delete_score(score_id: int, db: Db):
    delete_row(db, Score, score_id)


@router.delete("/space-scores/{score_id}", status_code=204)
def delete_space_score(score_id: int, db: Db):
    delete_row(db, SpaceScore, score_id)


@router.delete("/frogger-scores/{score_id}", status_code=204)
def delete_frogger_score(score_id: int, db: Db):
    delete_row(db, FroggerScore, score_id)

@router.delete("/catch-scores/{score_id}", status_code=204)
def delete_catch_score(score_id: int, db: Db):
    delete_row(db, CatchScore, score_id)

@router.delete("/memory-scores/{score_id}", status_code=204)
def delete_memory_score(score_id: int, db: Db):
    delete_row(db, MemoryScore, score_id)

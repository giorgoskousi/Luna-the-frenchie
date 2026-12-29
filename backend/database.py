import os
from collections.abc import Iterator
from pathlib import Path

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

DEFAULT_DB = Path(__file__).resolve().parent / "portfolio.db"
DATABASE_URL = os.getenv("DATABASE_URL", f"sqlite:///{DEFAULT_DB.as_posix()}")

if DATABASE_URL.startswith("sqlite"):
    # FastAPI may open and use a session from different worker threads.
    options = {"connect_args": {"check_same_thread": False}}
else:
    # Hosted databases such as Neon close idle connections: check one before using it.
    options = {"pool_pre_ping": True}
engine = create_engine(DATABASE_URL, **options)
SessionLocal = sessionmaker(bind=engine)


class Base(DeclarativeBase):
    pass


def get_db() -> Iterator[Session]:
    with SessionLocal() as session:
        yield session

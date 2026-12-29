"""The users table, password hashing and the JWT session cookie."""

import hashlib
import logging
from datetime import datetime, timedelta, timezone
from typing import Annotated

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import Argon2Error
from fastapi import Cookie, Depends, HTTPException, Request, Response
from sqlalchemy import String, select
from sqlalchemy.orm import Mapped, Session, mapped_column

from .config import SECRET_KEY, setting
from .database import Base, get_db

COOKIE_NAME = "session"
SESSION = timedelta(days=7)
ADMIN_USERNAME = " ".join((setting("ADMIN_USERNAME") or "admin").split())
if not 3 <= len(ADMIN_USERNAME) <= 12:  # the size of the column, as for every username
    raise ValueError("ADMIN_USERNAME must be 3-12 characters")

hasher = PasswordHasher()
# Checked when the username is unknown, so both failures take the same time.
_DUMMY_HASH = hasher.hash("no such user")


class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(primary_key=True)
    username: Mapped[str] = mapped_column(String(12))
    # Lower-cased copy, so "Maria" and "maria" cannot both exist.
    username_key: Mapped[str] = mapped_column(String(24), unique=True)
    password_hash: Mapped[str] = mapped_column(String(200))
    is_admin: Mapped[bool] = mapped_column(default=False)


def find_user(db: Session, username: str) -> User | None:
    return db.scalar(select(User).where(User.username_key == username.casefold()))


def new_user(username: str, password: str, is_admin: bool = False) -> User:
    return User(
        username=username,
        username_key=username.casefold(),
        password_hash=hasher.hash(password),
        is_admin=is_admin,
    )


def password_matches(user: User | None, password: str) -> bool:
    try:
        hasher.verify(user.password_hash if user else _DUMMY_HASH, password)
    except Argon2Error:
        return False
    return user is not None


def ensure_admin(db: Session) -> None:
    """Creates or updates the administrator. Without ADMIN_PASSWORD there is nothing to do."""
    configured = setting("ADMIN_PASSWORD")
    if not configured:
        return
    admin = find_user(db, ADMIN_USERNAME)
    if admin is None:
        db.add(new_user(ADMIN_USERNAME, configured, is_admin=True))
    elif not admin.is_admin:
        # Someone signed up with this name. Their open session must not become an administrator's.
        logging.getLogger("uvicorn.error").warning(
            "ADMIN_USERNAME belongs to an ordinary account: no administrator was set up."
        )
        return
    elif not password_matches(admin, configured):
        admin.password_hash = hasher.hash(configured)
    # Only one administrator: an earlier name, such as "admin", loses the rights.
    for other in db.scalars(select(User).where(User.is_admin, User.username_key != ADMIN_USERNAME.casefold())):
        other.is_admin = False
    db.commit()


def account_mark(user: User) -> str:
    """Differs for every account (the hash is salted), and changes with the password."""
    return hashlib.sha256(user.password_hash.encode()).hexdigest()[:16]


def start_session(response: Response, request: Request, user: User) -> None:
    token = jwt.encode(
        {"sub": str(user.id), "acc": account_mark(user), "exp": datetime.now(timezone.utc) + SESSION},
        SECRET_KEY,
        algorithm="HS256",
    )
    response.set_cookie(
        COOKIE_NAME,
        token,
        max_age=int(SESSION.total_seconds()),
        httponly=True,  # scripts cannot read it
        samesite="strict",  # other sites cannot use it
        secure=request.url.scheme == "https",
    )


Db = Annotated[Session, Depends(get_db)]


def optional_user(
    db: Db, token: Annotated[str | None, Cookie(alias=COOKIE_NAME)] = None
) -> User | None:
    if token is None:
        return None
    try:
        claims = jwt.decode(
            token, SECRET_KEY, algorithms=["HS256"], options={"require": ["sub", "acc", "exp"]}
        )
        user = db.get(User, int(claims["sub"]))
        return user if user and claims["acc"] == account_mark(user) else None
    except (jwt.InvalidTokenError, ValueError):
        return None


OptionalUser = Annotated[User | None, Depends(optional_user)]


def require_user(user: OptionalUser) -> User:
    if user is None:
        raise HTTPException(401, "login_required")
    return user


CurrentUser = Annotated[User, Depends(require_user)]


def require_admin(user: CurrentUser) -> User:
    if not user.is_admin:
        raise HTTPException(403, "admin_only")
    return user

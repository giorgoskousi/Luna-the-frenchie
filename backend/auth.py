"""Sign up, log in, log out."""

from typing import Annotated

from fastapi import APIRouter, HTTPException, Request, Response
from pydantic import AfterValidator, BaseModel, ConfigDict, Field
from sqlalchemy.exc import IntegrityError

from .scores import clean_name
from .users import (
    ADMIN_USERNAME,
    COOKIE_NAME,
    Db,
    OptionalUser,
    find_user,
    new_user,
    password_matches,
    start_session,
)

router = APIRouter(prefix="/api/auth", tags=["auth"])


class SignUp(BaseModel):
    # Same rules as leaderboard names, since the username appears there.
    username: Annotated[str, AfterValidator(clean_name)]
    password: Annotated[str, Field(min_length=8, max_length=128)]


class LogIn(BaseModel):
    username: Annotated[str, Field(max_length=64)]
    password: Annotated[str, Field(max_length=128)]


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    username: str
    is_admin: bool


@router.post("/register", response_model=UserOut, status_code=201)
def register(data: SignUp, request: Request, response: Response, db: Db):
    # The admin's names stay reserved, even before ADMIN_PASSWORD has created the account.
    if data.username.casefold() in {"admin", ADMIN_USERNAME.casefold()} or find_user(db, data.username):
        raise HTTPException(409, "username_taken")
    user = new_user(data.username, data.password)
    db.add(user)
    try:
        db.commit()
    except IntegrityError:  # someone took the name a moment ago
        raise HTTPException(409, "username_taken") from None
    start_session(response, request, user)
    return user


@router.post("/login", response_model=UserOut)
def login(data: LogIn, request: Request, response: Response, db: Db):
    user = find_user(db, " ".join(data.username.split()))
    if not password_matches(user, data.password):
        raise HTTPException(401, "bad_credentials")
    start_session(response, request, user)
    return user


@router.post("/logout", status_code=204)
def logout(response: Response):
    response.delete_cookie(COOKIE_NAME)


@router.get("/me", response_model=UserOut | None)
def me(user: OptionalUser):
    """The logged-in user, or null for a guest."""
    return user

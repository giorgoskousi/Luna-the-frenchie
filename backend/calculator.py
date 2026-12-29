"""Daily food and water for a dog, and the dog saved on a user's profile.

Calories follow the usual veterinary method:
    RER (resting energy requirement) = 70 x weight_kg ^ 0.75
    DER (daily energy requirement)   = RER x a factor for age and activity
The result is an estimate for a healthy dog, not veterinary advice.
"""

from enum import StrEnum
from typing import Annotated

from fastapi import APIRouter
from pydantic import AfterValidator, BaseModel, Field
from sqlalchemy import ForeignKey, String, select
from sqlalchemy.orm import Mapped, mapped_column

from .database import Base
from .users import CurrentUser, Db

WEIGHT_MIN = 0.5
WEIGHT_MAX = 100
NAME_MAX = 30
KCAL_PER_GRAM = 3.5  # a typical dry food: 350 kcal per 100 g
# A healthy dog needs about as many ml of water a day as kcal (food moisture included).
WATER_ML_PER_KCAL = 1.0


class Age(StrEnum):
    PUPPY = "puppy"
    ADULT = "adult"
    SENIOR = "senior"


class Activity(StrEnum):
    LOW = "low"
    NORMAL = "normal"
    HIGH = "high"


# DER = RER x factor
FACTORS = {
    Age.PUPPY: {Activity.LOW: 2.0, Activity.NORMAL: 2.5, Activity.HIGH: 3.0},
    Age.ADULT: {Activity.LOW: 1.4, Activity.NORMAL: 1.6, Activity.HIGH: 2.0},
    Age.SENIOR: {Activity.LOW: 1.2, Activity.NORMAL: 1.4, Activity.HIGH: 1.6},
}

router = APIRouter(prefix="/api/calculator", tags=["calculator"])


class DogProfile(Base):
    __tablename__ = "dog_profiles"

    id: Mapped[int] = mapped_column(primary_key=True)
    # One saved dog per user.
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), unique=True)
    name: Mapped[str] = mapped_column(String(NAME_MAX))
    weight: Mapped[float]
    age: Mapped[str] = mapped_column(String(10))
    activity: Mapped[str] = mapped_column(String(10))


def clean_name(value: str) -> str:
    name = " ".join(value.split())
    if not 1 <= len(name) <= NAME_MAX or not name.isprintable():
        raise ValueError(f"name must be 1-{NAME_MAX} characters")
    return name


class DogIn(BaseModel):
    weight: Annotated[float, Field(ge=WEIGHT_MIN, le=WEIGHT_MAX, allow_inf_nan=False)]
    age: Age
    activity: Activity


class NamedDogIn(DogIn):
    name: Annotated[str, AfterValidator(clean_name)]


class Needs(BaseModel):
    calories: int
    food_grams: int
    water_ml: int


class SavedDog(NamedDogIn):
    needs: Needs


class Profile(BaseModel):
    dog: SavedDog | None


def daily_needs(weight: float, age: Age, activity: Activity) -> Needs:
    calories = 70 * weight**0.75 * FACTORS[age][activity]
    return Needs(
        calories=round(calories),
        food_grams=round(calories / KCAL_PER_GRAM / 5) * 5,  # to the nearest 5 g
        water_ml=round(calories * WATER_ML_PER_KCAL / 10) * 10,  # to the nearest 10 ml
    )


def saved_dog(row: DogProfile) -> SavedDog:
    return SavedDog(
        name=row.name,
        weight=row.weight,
        age=row.age,
        activity=row.activity,
        needs=daily_needs(row.weight, Age(row.age), Activity(row.activity)),
    )


def own_dog(db: Db, user_id: int) -> DogProfile | None:
    return db.scalar(select(DogProfile).where(DogProfile.user_id == user_id))


@router.post("", response_model=Needs)
def calculate(dog: DogIn):
    return daily_needs(dog.weight, dog.age, dog.activity)


@router.get("/profile", response_model=Profile)
def read_profile(user: CurrentUser, db: Db):
    row = own_dog(db, user.id)
    return Profile(dog=saved_dog(row) if row else None)


@router.put("/profile", response_model=Profile)
def save_profile(dog: NamedDogIn, user: CurrentUser, db: Db):
    row = own_dog(db, user.id) or DogProfile(user_id=user.id)
    row.name, row.weight, row.age, row.activity = dog.name, dog.weight, dog.age, dog.activity
    db.add(row)
    db.commit()
    return Profile(dog=saved_dog(row))

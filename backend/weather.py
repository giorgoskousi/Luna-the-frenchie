"""Current weather of a city, from the free Open-Meteo API (no key needed).

The response holds no texts for the visitor, only a condition code and place names in both
languages. The front end chooses what Luna says.
"""

import json
import re
import threading
import time
from functools import lru_cache
from http.client import HTTPException as BrokenResponse
from typing import Annotated, Literal
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import urlopen

from fastapi import APIRouter, HTTPException, Query, status
from pydantic import BaseModel

GEOCODING_URL = "https://geocoding-api.open-meteo.com/v1"
FORECAST_URL = "https://api.open-meteo.com/v1/forecast"
TIMEOUT_SECONDS = 4
CACHE_SECONDS = 15 * 60  # how long a city's weather is reused
CACHE_SIZE = 500
LANGS = ("el", "en")
GREEK = re.compile(r"[\u0370-\u03ff\u1f00-\u1fff]")

# WMO weather codes, as Open-Meteo returns them.
CONDITIONS = {
    "clear": (0, 1),
    "cloudy": (2, 3),
    "fog": (45, 48),
    "rain": (51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82),
    "snow": (71, 73, 75, 77, 85, 86),
    "storm": (95, 96, 99),
}
Condition = Literal["clear", "cloudy", "fog", "rain", "snow", "storm"]

router = APIRouter(prefix="/api/weather", tags=["weather"])


class Names(BaseModel):
    el: str
    en: str


class Weather(BaseModel):
    city: Names
    country: Names
    temperature: float
    condition: Condition
    is_day: bool


def fetch(url: str, **params) -> dict:
    address = f"{url}?{urlencode(params)}"
    try:
        with urlopen(address, timeout=TIMEOUT_SECONDS) as response:
            return json.load(response)
    except HTTPError:
        raise  # it did answer (e.g. over its limit), so asking again will not help
    except OSError:
        # A connection now and then hangs; a second one normally goes straight through.
        with urlopen(address, timeout=TIMEOUT_SECONDS) as response:
            return json.load(response)


# A city does not move, so the same search is not repeated. Failed requests are not cached.
@lru_cache(maxsize=256)
def find_place(city: str) -> dict | None:
    # Open-Meteo only matches Greek spelling when asked to search in Greek.
    searched = "el" if GREEK.search(city) else "en"
    results = fetch(f"{GEOCODING_URL}/search", name=city, count=1, language=searched).get("results")
    if not results:
        return None
    found = results[0]
    other = next(lang for lang in LANGS if lang != searched)
    names = {searched: found, other: fetch(f"{GEOCODING_URL}/get", id=found["id"], language=other)}
    return {
        "latitude": found["latitude"],
        "longitude": found["longitude"],
        "city": {lang: names[lang]["name"] for lang in LANGS},
        "country": {lang: names[lang].get("country", "") for lang in LANGS},
    }


def condition_of(code: int) -> str:
    return next((name for name, codes in CONDITIONS.items() if code in codes), "cloudy")


# Conditions by position, with the time they were fetched. Emptied by a restart.
_forecasts: dict[tuple[float, float], tuple[float, dict]] = {}
_lock = threading.Lock()


def current_conditions(latitude: float, longitude: float) -> dict:
    key = (latitude, longitude)
    now = time.monotonic()
    with _lock:
        cached = _forecasts.get(key)
    if cached and now - cached[0] < CACHE_SECONDS:
        return cached[1]

    current = fetch(
        FORECAST_URL,
        latitude=latitude,
        longitude=longitude,
        current="temperature_2m,weather_code,is_day",
    )["current"]
    # Read every value before storing, so a broken answer is never remembered.
    conditions = {
        "temperature": float(current["temperature_2m"]),
        "condition": condition_of(int(current["weather_code"])),
        "is_day": bool(current["is_day"]),
    }
    with _lock:
        _forecasts.pop(key, None)  # so the newest entry is last
        _forecasts[key] = (now, conditions)
        while len(_forecasts) > CACHE_SIZE:
            del _forecasts[next(iter(_forecasts))]
    return conditions


@router.get("", response_model=Weather)
def current_weather(city: Annotated[str, Query(max_length=60)]):
    name = " ".join(city.split()).casefold()
    if len(name) < 2:
        raise HTTPException(422, "city_too_short")

    try:
        place = find_place(name)
        if place is None:
            raise HTTPException(status.HTTP_404_NOT_FOUND, "city_not_found")
        return {
            "city": place["city"],
            "country": place["country"],
            **current_conditions(place["latitude"], place["longitude"]),
        }
    except (OSError, BrokenResponse, ValueError, KeyError, IndexError, TypeError, AttributeError) as error:
        # Unreachable, too slow, over its limit, or an answer we don't understand.
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "weather_unavailable") from error

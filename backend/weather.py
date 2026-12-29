"""Current weather of a city, from WeatherAPI.com (needs WEATHER_API_KEY).

The response holds a condition code, and the place and the service's description of the sky
in both languages. The front end chooses what Luna says.
"""

import json
import re
import threading
import time
from http.client import HTTPException as BrokenResponse
from typing import Annotated, Literal
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

from fastapi import APIRouter, HTTPException, Query, status
from pydantic import BaseModel

from .config import WEATHER_API_KEY
from .weather_places import known_city, latin, names_for

CURRENT_URL = "https://api.weatherapi.com/v1/current.json"
TIMEOUT_SECONDS = 4
CACHE_SECONDS = 15 * 60  # how long a city's weather is reused
CACHE_SIZE = 500
NO_SUCH_PLACE = 1006  # the service's error code
# Letters and what place names are written with. This also keeps out the service's special
# searches, such as "auto:ip" or coordinates.
PLACE_NAME = re.compile(r"(?:[^\W\d_]|[ .'’,\-])+")

# The service's condition codes. Anything not listed counts as cloudy.
CONDITIONS = {
    "clear": (1000,),
    "fog": (1030, 1135, 1147),
    "rain": (1063, 1072, 1150, 1153, 1168, 1171, 1180, 1183, 1186, 1189, 1192, 1195, 1198, 1201,
             1240, 1243, 1246),
    "snow": (1066, 1069, 1114, 1117, 1204, 1207, 1210, 1213, 1216, 1219, 1222, 1225, 1237, 1249,
             1252, 1255, 1258, 1261, 1264),
    "storm": (1087, 1273, 1276, 1279, 1282),
}
Condition = Literal["clear", "cloudy", "fog", "rain", "snow", "storm"]

router = APIRouter(prefix="/api/weather", tags=["weather"])


class Names(BaseModel):
    el: str
    en: str


class Weather(BaseModel):
    city: Names
    country: Names
    description: Names
    temperature: float
    condition: Condition
    is_day: bool


def fetch(query: str, lang: str) -> dict | None:
    """The service's answer, or None when it knows no such place."""
    parameters = {"key": WEATHER_API_KEY, "q": query}
    if lang != "en":  # English is what it answers without "lang"
        parameters["lang"] = lang
    request = Request(f"{CURRENT_URL}?{urlencode(parameters)}", headers={"User-Agent": "luna-portfolio/1.0"})
    for attempt in (1, 2):
        try:
            with urlopen(request, timeout=TIMEOUT_SECONDS) as response:
                return json.load(response)
        except HTTPError as error:
            # It did answer, so asking again will not help.
            if error.code == 400 and json.load(error)["error"]["code"] == NO_SUCH_PLACE:
                return None
            raise
        except OSError:
            # A connection now and then hangs; a second one normally goes straight through.
            if attempt == 2:
                raise


def condition_of(code: int) -> str:
    return next((name for name, codes in CONDITIONS.items() if code in codes), "cloudy")


# Answers by search, with the time they were fetched. Emptied by a restart. Unknown places
# are remembered too, so they do not use up the quota; failed requests are not.
_forecasts: dict[str, tuple[float, dict | None]] = {}
_lock = threading.Lock()


def current_conditions(query: str) -> dict | None:
    now = time.monotonic()
    with _lock:
        cached = _forecasts.get(query)
    if cached and now - cached[0] < CACHE_SECONDS:
        return cached[1]

    english = fetch(query, "en")
    found = None
    if english is not None:
        greek = fetch(query, "el")
        current = english["current"]
        # Read every value before storing, so a broken answer is never remembered.
        found = {
            "found_city": str(english["location"]["name"]),
            "found_country": str(english["location"]["country"]),
            "description": {
                "el": str(greek["current"]["condition"]["text"]).strip(),
                "en": str(current["condition"]["text"]).strip(),
            },
            "temperature": float(current["temp_c"]),
            "condition": condition_of(int(current["condition"]["code"])),
            "is_day": bool(current["is_day"]),
        }
    with _lock:
        _forecasts.pop(query, None)  # so the newest entry is last
        _forecasts[query] = (now, found)
        while len(_forecasts) > CACHE_SIZE:
            del _forecasts[next(iter(_forecasts))]
    return found


@router.get("", response_model=Weather)
def current_weather(city: Annotated[str, Query(max_length=60)]):
    name = " ".join(city.split())
    if len(name) < 2:
        raise HTTPException(422, "city_too_short")
    if not PLACE_NAME.fullmatch(name):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "city_not_found")
    if not WEATHER_API_KEY:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "weather_unavailable")

    known = known_city(name)
    query = known[0] if known else latin(name)
    try:
        found = current_conditions(query)
        if found is None:
            raise HTTPException(status.HTTP_404_NOT_FOUND, "city_not_found")
        place_city, country = names_for(name, found["found_city"], found["found_country"])
        return {**found, "city": place_city, "country": country}
    except (OSError, BrokenResponse, ValueError, KeyError, IndexError, TypeError, AttributeError):
        # Unreachable, too slow, over its limit, or an answer we don't understand.
        # "from None": the address in the original error holds the key.
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, "weather_unavailable") from None

"""Greek place names. WeatherAPI.com only understands Latin letters and answers in English.

Well-known places are translated with the tables below; any other Greek name is spelled in
Latin letters, which the service usually recognises.
"""

import unicodedata

# (what is searched, the name in English, the name in Greek)
CITIES = [
    ("Athens, Greece", "Athens", "Αθήνα"),
    ("Thessaloniki, Greece", "Thessaloniki", "Θεσσαλονίκη"),
    ("Patra, Greece", "Patra", "Πάτρα"),
    ("Heraklion, Greece", "Heraklion", "Ηράκλειο"),
    ("Larisa, Greece", "Larisa", "Λάρισα"),
    ("Volos, Greece", "Volos", "Βόλος"),
    ("Ioannina, Greece", "Ioannina", "Ιωάννινα"),
    ("Chania, Greece", "Chania", "Χανιά"),
    ("Rhodes, Greece", "Rhodes", "Ρόδος"),
    ("Kerkyra, Greece", "Corfu", "Κέρκυρα"),
    ("37.567,22.802", "Nafplio", "Ναύπλιο"),  # by position: by name it is found in the USA
    ("Kalamata, Greece", "Kalamata", "Καλαμάτα"),
    ("Kavala, Greece", "Kavala", "Καβάλα"),
    ("Piraeus, Greece", "Piraeus", "Πειραιάς"),
    ("London, United Kingdom", "London", "Λονδίνο"),
    ("Paris, France", "Paris", "Παρίσι"),
    ("Rome, Italy", "Rome", "Ρώμη"),
    ("Berlin, Germany", "Berlin", "Βερολίνο"),
    ("Madrid, Spain", "Madrid", "Μαδρίτη"),
    ("Vienna, Austria", "Vienna", "Βιέννη"),
    ("Brussels, Belgium", "Brussels", "Βρυξέλλες"),
    ("Lisbon, Portugal", "Lisbon", "Λισαβόνα"),
    ("Amsterdam, Netherlands", "Amsterdam", "Άμστερνταμ"),
    ("Moscow, Russia", "Moscow", "Μόσχα"),
    ("Istanbul, Turkey", "Istanbul", "Κωνσταντινούπολη"),
    ("Nicosia, Cyprus", "Nicosia", "Λευκωσία"),
    ("Limassol, Cyprus", "Limassol", "Λεμεσός"),
    ("New York", "New York", "Νέα Υόρκη"),
    ("Tokyo, Japan", "Tokyo", "Τόκιο"),
    ("Cairo, Egypt", "Cairo", "Κάιρο"),
]
COUNTRIES = {
    "Greece": "Ελλάδα", "Cyprus": "Κύπρος", "United Kingdom": "Ηνωμένο Βασίλειο", "France": "Γαλλία",
    "Italy": "Ιταλία", "Germany": "Γερμανία", "Spain": "Ισπανία", "Austria": "Αυστρία",
    "Belgium": "Βέλγιο", "Portugal": "Πορτογαλία", "Netherlands": "Ολλανδία", "Russia": "Ρωσία",
    "Turkey": "Τουρκία", "Japan": "Ιαπωνία", "Egypt": "Αίγυπτος",
    "United States of America": "ΗΠΑ", "USA": "ΗΠΑ",
}

# Pairs of letters first, then single letters.
PAIRS = {
    "ου": "ou", "ει": "i", "οι": "i", "αι": "e", "αυ": "av", "ευ": "ev",
    "μπ": "b", "ντ": "d", "γκ": "g", "γγ": "ng", "τσ": "ts", "τζ": "tz",
}
LETTERS = dict(zip("αβγδεζηθικλμνξοπρσςτυφχψω", [
    "a", "v", "g", "d", "e", "z", "i", "th", "i", "k", "l", "m", "n", "x", "o", "p", "r",
    "s", "s", "t", "y", "f", "ch", "ps", "o",
]))


def plain(name: str) -> str:
    """Lower case without accents, so "Αθήνα" and "αθηνα" are the same."""
    decomposed = unicodedata.normalize("NFD", name.casefold())
    return "".join(c for c in decomposed if not unicodedata.combining(c))


def latin(name: str) -> str:
    """A Greek name in Latin letters; other text stays as it is."""
    text, result, i = plain(name), "", 0
    while i < len(text):
        pair = PAIRS.get(text[i : i + 2])
        result += pair if pair else LETTERS.get(text[i], text[i])
        i += 2 if pair else 1
    return result


# casefold() writes the final "ς" as "σ", so both spellings of a name meet here.
_BY_NAME = {plain(name): city for city in CITIES for name in city[1:]}


def known_city(name: str) -> tuple[str, str, str] | None:
    return _BY_NAME.get(plain(name))


def is_greek(name: str) -> bool:
    return any(c in LETTERS for c in plain(name))


def names_for(typed: str, found_city: str, found_country: str) -> tuple[dict, dict]:
    """City and country in both languages, for what the visitor typed and the service found."""
    known = known_city(typed)
    if known:
        city = {"el": known[2], "en": known[1]}
    elif is_greek(typed):
        city = {"el": typed.title(), "en": found_city}
    else:
        city = {"el": found_city, "en": found_city}
    return city, {"el": COUNTRIES.get(found_country, found_country), "en": found_country}

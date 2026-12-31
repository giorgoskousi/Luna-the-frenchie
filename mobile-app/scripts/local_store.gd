extends Node
## Autoload "LocalStore": everything that works offline, kept in user://save_data.json.

signal language_changed(language: String)
signal theme_changed(theme: String)
signal sound_changed(on: bool)
signal music_changed(on: bool)
signal volume_changed
signal reminders_changed

const SAVE_PATH := "user://save_data.json"
const LANGUAGES: Array[String] = ["el", "en"]
const THEMES: Array[String] = ["retro", "space"]
const GAMES: Array[String] = ["runner", "space", "frogger", "catch", "memory"]
const CATEGORIES: Array[String] = ["birthday", "doctor", "personal", "pet"]
const TOP_SIZE := 10
# Where the volume bars start. The app's normal level is here; above it is louder.
const DEFAULT_VOLUME := 0.7
# Everybody has Luna's birthday: it is not stored and cannot be deleted.
const LUNA_BIRTHDAY := {
	"id": 0, "title": "", "category": "pet", "day": "2023-08-14", "hour": 10, "minute": 0,
	"note": "", "yearly": true, "builtin": true,
}

# Food calculator: the same numbers as backend/calculator.py on the server.
const WEIGHT_MIN := 0.5
const WEIGHT_MAX := 100.0
const KCAL_PER_GRAM := 3.5
const WATER_ML_PER_KCAL := 1.0
const FACTORS := {
	"puppy": {"low": 2.0, "normal": 2.5, "high": 3.0},
	"adult": {"low": 1.4, "normal": 1.6, "high": 2.0},
	"senior": {"low": 1.2, "normal": 1.4, "high": 1.6},
}

var data: Dictionary = _defaults()

var language: String:
	get: return data.settings.language
	set(value):
		if value in LANGUAGES and value != language:
			data.settings.language = value
			save()
			language_changed.emit(value)

var theme: String:
	get: return data.settings.theme
	set(value):
		if value in THEMES and value != theme:
			data.settings.theme = value
			save()
			theme_changed.emit(value)


var sound: bool:
	get: return data.settings.sound
	set(value):
		if value != sound:
			data.settings.sound = value
			save()
			sound_changed.emit(value)


var music: bool:
	get: return data.settings.music
	set(value):
		if value != music:
			data.settings.music = value
			save()
			music_changed.emit(value)


## How loud, from 0 to 1.
var music_volume: float:
	get: return clampf(data.settings.music_level, 0.0, 1.0)
	set(value):
		if not is_equal_approx(value, music_volume):
			data.settings.music_level = clampf(value, 0.0, 1.0)
			save()
			volume_changed.emit()


var sfx_volume: float:
	get: return clampf(data.settings.sfx_level, 0.0, 1.0)
	set(value):
		if not is_equal_approx(value, sfx_volume):
			data.settings.sfx_level = clampf(value, 0.0, 1.0)
			save()
			volume_changed.emit()


## The place saved on the weather screen: {query, el, en}, or {} if there is none.
var favorite_city: Dictionary:
	get: return data.settings.get("favorite_city", {})
	set(value):
		data.settings["favorite_city"] = value
		save()


func _ready() -> void:
	load_data()


func _defaults() -> Dictionary:
	return {
		"version": 1,
		"settings": {"language": "el", "theme": "retro", "sound": true, "music": true,
				"sfx_level": DEFAULT_VOLUME, "music_level": DEFAULT_VOLUME},
		"records": {"runner": [], "space": [], "frogger": [], "catch": [], "memory": []},
		"dog": {},
		"reminders": [],
		"next_reminder_id": 1,
		"notified": {},  # reminder id -> the day it last rang
	}


# ---------- File ----------

func load_data() -> void:
	data = _defaults()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		# Keep the damaged file aside instead of overwriting it on the next save.
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".bak")
		push_warning("save_data.json was unreadable; moved to .bak")
		return
	_merge(data, parsed)
	_convert_old_volumes(data.settings)


## Until the bars got room above the normal level, 1.0 was the normal one ("music_volume",
## "sfx_volume"). Converted, so that the app sounds as loud as before.
func _convert_old_volumes(settings: Dictionary) -> void:
	for kind: String in ["music", "sfx"]:
		var old: Variant = settings.get(kind + "_volume")
		if old is float:
			settings[kind + "_level"] = old * DEFAULT_VOLUME
		settings.erase(kind + "_volume")


## Copies saved values over the defaults, so keys added in later versions still exist.
func _merge(target: Dictionary, saved: Dictionary) -> void:
	for key: String in saved:
		if not target.has(key):
			target[key] = saved[key]
		elif target[key] is Dictionary and saved[key] is Dictionary:
			_merge(target[key], saved[key])
		elif typeof(target[key]) == typeof(saved[key]):
			target[key] = saved[key]
		elif target[key] is int and saved[key] is float:  # JSON has only floats
			target[key] = int(saved[key])


func save() -> bool:
	# Write aside and rename, so a killed app never leaves half a file.
	var temp := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write save data: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return DirAccess.rename_absolute(temp, SAVE_PATH) == OK


# ---------- Records ----------

## Adds a score; returns its place in the local Top 10 (1-10), or 0 if it did not make it.
func add_record(game: String, score: int, player: String = "") -> int:
	if game not in GAMES or score <= 0:
		return 0
	var list: Array = data.records[game]
	var place := 0
	while place < list.size() and int(list[place].score) >= score:
		place += 1
	if place >= TOP_SIZE:
		return 0
	list.insert(place, {"name": player, "score": score, "date": today()})
	if list.size() > TOP_SIZE:
		list.resize(TOP_SIZE)
	save()
	return place + 1


func get_records(game: String) -> Array:
	return data.records.get(game, []).duplicate(true)


func best_score(game: String) -> int:
	var list: Array = data.records.get(game, [])
	return 0 if list.is_empty() else int(list[0].score)


# ---------- Dog & food calculator ----------

## Returns {calories, food_grams, water_ml}, or {} for invalid values.
func daily_needs(weight: float, age: String, activity: String) -> Dictionary:
	if not (weight >= WEIGHT_MIN and weight <= WEIGHT_MAX):
		return {}
	if not FACTORS.has(age) or not FACTORS[age].has(activity):
		return {}
	var calories: float = 70.0 * pow(weight, 0.75) * FACTORS[age][activity]
	return {
		"calories": roundi(calories),
		"food_grams": roundi(calories / KCAL_PER_GRAM / 5.0) * 5,
		"water_ml": roundi(calories * WATER_ML_PER_KCAL / 10.0) * 10,
	}


## Saves the dog; returns false for invalid values.
func save_dog(dog_name: String, weight: float, age: String, activity: String) -> bool:
	var clean := dog_name.strip_edges()
	if clean.is_empty() or clean.length() > 30 or daily_needs(weight, age, activity).is_empty():
		return false
	data.dog = {"name": clean, "weight": weight, "age": age, "activity": activity}
	return save()


## The saved dog with its daily needs, or {} if there is none.
func get_dog() -> Dictionary:
	var dog: Dictionary = data.dog.duplicate()
	if not dog.is_empty():
		dog["needs"] = daily_needs(dog.weight, dog.age, dog.activity)
	return dog


# ---------- Calendar & reminders ----------

func today() -> String:
	return Time.get_date_string_from_system()  # local date, YYYY-MM-DD


## day is "YYYY-MM-DD". Returns the new id, or 0 for invalid values.
func add_reminder(title: String, category: String, day: String, hour: int = 10,
		note: String = "", yearly: bool = false, minute: int = 0) -> int:
	var clean := title.strip_edges()
	if clean.is_empty() or clean.length() > 80 or note.length() > 500:
		return 0
	if category not in CATEGORIES or hour < 0 or hour > 23 or minute < 0 or minute > 59 or not _is_date(day):
		return 0
	if not yearly and day < today():
		return 0
	var id := int(data.next_reminder_id)
	data.next_reminder_id = id + 1
	data.reminders.append({
		"id": id, "title": clean, "category": category, "day": day,
		"hour": hour, "minute": minute, "note": note.strip_edges(), "yearly": yearly,
	})
	# A time that has already gone by today should not ring the moment it is saved.
	if _next_day(day, yearly, today()) == today() and hour * 60 + minute <= _minutes_now():
		data.notified[str(id)] = today()
	save()
	reminders_changed.emit()
	return id


func remove_reminder(id: int) -> void:
	for i in data.reminders.size():
		if int(data.reminders[i].id) == id:
			data.reminders.remove_at(i)
			save()
			reminders_changed.emit()
			return


## All reminders with next_day, is_past and is_today: coming ones first, then the past.
func get_reminders() -> Array[Dictionary]:
	var now := today()
	var result: Array[Dictionary] = []
	for saved: Dictionary in [LUNA_BIRTHDAY] + data.reminders:
		var item := saved.duplicate()
		item.id = int(item.id)
		item.hour = int(item.hour)
		item["minute"] = int(item.get("minute", 0))
		item["builtin"] = item.get("builtin", false)
		item["next_day"] = _next_day(item.day, item.yearly, now)
		item["is_past"] = item.next_day < now
		item["is_today"] = item.next_day == now
		result.append(item)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.is_past != b.is_past:
			return b.is_past
		if a.next_day != b.next_day:
			return a.next_day < b.next_day
		return a.hour * 60 + a.minute < b.hour * 60 + b.minute)
	return result


func todays_reminders() -> Array[Dictionary]:
	return get_reminders().filter(func(item: Dictionary) -> bool: return item.is_today)


## Today's reminders whose time has come and have not rung yet.
func due_reminders() -> Array[Dictionary]:
	var now := _minutes_now()
	return todays_reminders().filter(func(item: Dictionary) -> bool:
		return item.hour * 60 + item.minute <= now and data.notified.get(str(item.id), "") != today())


func mark_notified(items: Array[Dictionary]) -> void:
	for item in items:
		data.notified[str(item.id)] = today()
	save()


func _minutes_now() -> int:
	var time := Time.get_time_dict_from_system()
	return time.hour * 60 + time.minute


func _next_day(day: String, yearly: bool, now: String) -> String:
	if not yearly or day >= now:
		return day
	var year := now.left(4).to_int()
	var next := _in_year(day, year)
	return next if next >= now else _in_year(day, year + 1)


## The same day and month in another year; 29 February becomes the 28th when needed.
func _in_year(day: String, year: int) -> String:
	var month := day.substr(5, 2).to_int()
	var number := mini(day.substr(8, 2).to_int(), _days_in(year, month))
	return "%04d-%02d-%02d" % [year, month, number]


func _days_in(year: int, month: int) -> int:
	if month == 2:
		var leap := year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
		return 29 if leap else 28
	return 30 if month in [4, 6, 9, 11] else 31


func _is_date(day: String) -> bool:
	var parts := day.split("-")
	if day.length() != 10 or parts.size() != 3:
		return false
	var year := parts[0].to_int()
	var month := parts[1].to_int()
	var number := parts[2].to_int()
	if year < 1900 or year > 2100 or month < 1 or month > 12:
		return false
	# Formatting back rejects letters, signs and missing zeros.
	return number >= 1 and number <= _days_in(year, month) \
			and day == "%04d-%02d-%02d" % [year, month, number]

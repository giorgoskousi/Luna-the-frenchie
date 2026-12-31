extends "res://scripts/screen.gd"
## The weather of a city, through our server.

const ICONS := {"clear": "☀", "cloudy": "☁", "fog": "🌫", "rain": "🌧", "snow": "❄", "storm": "⛈"}
const LUNA_SAYS := {
	"clear": ["Γαβ! Τέλειος καιρός για βόλτα!", "Woof! Perfect weather for a walk!"],
	"cloudy": ["Συννεφιά, αλλά η βόλτα γίνεται!", "Cloudy, but a walk still works!"],
	"fog": ["Ομίχλη! Μείνε κοντά μου.", "Foggy! Stay close to me."],
	"rain": ["Βρέχει... μήπως παίξουμε μέσα;", "It's raining... shall we play inside?"],
	"snow": ["Χιόνι! Φέρε το παλτουδάκι μου!", "Snow! Bring my little coat!"],
	"storm": ["Καταιγίδα! Κρύβομαι στον καναπέ.", "A storm! I'm hiding on the sofa."],
}
const ERRORS := {
	"city_not_found": ["Δεν βρήκα αυτή την πόλη.", "I couldn't find that city."],
	"city_too_short": ["Γράψε τουλάχιστον 2 γράμματα.", "Type at least 2 letters."],
	"invalid": ["Το όνομα της πόλης δεν είναι έγκυρο.", "That city name is not valid."],
	"weather_unavailable": ["Ο καιρός δεν είναι διαθέσιμος τώρα.", "Weather is unavailable right now."],
}
const OFFLINE := ["Δεν υπάρχει σύνδεση με τον server.", "Cannot reach the server."]

@onready var _city: LineEdit = %CityEdit
@onready var _search: Button = %SearchButton
@onready var _save: Button = %SaveButton
@onready var _favorite: Button = %FavoriteButton
@onready var _luna: BoxContainer = %Luna
# button -> [Greek name, English name]
@onready var _cities := {
	%AthensButton: ["Αθήνα", "Athens"],
	%ThessalonikiButton: ["Θεσσαλονίκη", "Thessaloniki"],
}

var _latest := 0  # only the answer to the latest search is shown


func title() -> Array:
	return ["Τι καιρό κάνει;", "What's the weather?"]


func _ready() -> void:
	super()
	_city.placeholder_text = UI.pick(["Άλλη πόλη...", "Another city..."])
	_search.text = UI.pick(["🔍 Αναζήτηση", "🔍 Search"])
	_save.text = UI.pick(["⭐ Αποθήκευση", "⭐ Save"])
	sky.luna = _luna
	_say(UI.pick(["Γαβ! Διάλεξε πόλη.", "Woof! Pick a city."]))
	for button: Button in _cities:
		button.text = UI.pick(_cities[button])
		button.pressed.connect(_load.bind(_cities[button][1]))
	_search.pressed.connect(func() -> void: _load(_city.text))
	_city.text_submitted.connect(_load)
	_save.pressed.connect(_on_save)
	_favorite.pressed.connect(func() -> void: _load(LocalStore.favorite_city.query))
	_show_favorite()


func _say(text: String) -> void:
	_luna.say(func() -> String: return text)


func _show_favorite() -> void:
	var favorite := LocalStore.favorite_city
	_favorite.visible = not favorite.is_empty()
	if _favorite.visible:
		_favorite.text = "⭐ " + str(favorite.get(LocalStore.language, favorite.query))


## Looks the typed place up and keeps it, unless the server does not know it. Without an answer
## (offline, or the weather service is down) it is kept as typed.
func _on_save() -> void:
	var query := _city.text.strip_edges()
	var reply := await _load(query)
	if reply.is_empty() or reply.code in ["city_not_found", "invalid"]:
		return
	var names: Dictionary = reply.data.city if reply.ok else {"el": query, "en": query}
	LocalStore.favorite_city = {"query": query, "el": names.el, "en": names.en}
	_show_favorite()


## Shows the weather and returns the server's reply, or {} if nothing was asked or a later
## search has taken over.
func _load(city: String) -> Dictionary:
	if city.strip_edges().length() < 2:
		_say(UI.pick(ERRORS["city_too_short"]))
		return {}
	_latest += 1
	var request := _latest
	_say(UI.pick(["Ψάχνω...", "Looking..."]))
	var reply := await Api.get_weather(city)
	if request != _latest:
		return {}
	if not reply.ok:
		_say(UI.pick(ERRORS.get(reply.code, OFFLINE)))
		return reply
	LocalStore.data.settings["weather_city"] = city.strip_edges()
	LocalStore.save()
	var data: Dictionary = reply.data
	var language := LocalStore.language
	_say("%s %s, %s\n%d°C · %s\n%s" % [
		ICONS.get(data.condition, "☁"), data.city[language], data.country[language],
		roundi(data.temperature), data.description[language],
		UI.pick(LUNA_SAYS.get(data.condition, LUNA_SAYS["cloudy"])),
	])
	await get_tree().process_frame  # the bubble takes its new height first
	page.ensure_control_visible(_luna)  # upright, she is above the buttons
	return reply

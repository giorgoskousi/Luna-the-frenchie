extends Control
## Home screen: Luna, her speech bubble, the tour and the five sections.

# A section opens its scene once the file exists; until then Luna says it is coming.
const SECTION_SCENES := {
	"games": "res://scenes/games_menu.tscn",
	"calendar": "res://scenes/calendar.tscn",
	"food": "res://scenes/food_calculator.tscn",
	"weather": "res://scenes/weather.tscn",
	"chat": "res://scenes/chat.tscn",
}
# [Greek, English]
const BUTTON_TEXTS := {
	"games": ["🎮 Παιχνίδια", "🎮 Games"],
	"calendar": ["📅 Ημερολόγιο & Υπενθυμίσεις", "📅 Calendar & Reminders"],
	"food": ["🍖 Υπολογιστής Τροφής", "🍖 Food Calculator"],
	"weather": ["⛅ Τι καιρό κάνει;", "⛅ What's the weather?"],
	"chat": ["💬 Ρώτα τη Luna (AI)", "💬 Ask Luna (AI)"],
	"login": ["👤 Σύνδεση", "👤 Log in"],
}
const WELCOME := [
	"Γαβ! Καλώς ήρθες! Είμαι η Luna, η ξεναγός σου. Τι θέλεις να κάνουμε;",
	"Woof! Welcome! I'm Luna, your guide. What would you like to do?",
]
const BIRTHDAY := [
	"Γαβ! Σήμερα έχω γενέθλια! 🎂 Θα μου πεις χρόνια πολλά;",
	"Woof! It's my birthday today! 🎂 Will you wish me well?",
]
const REMINDERS := ["Γαβ! Μην ξεχάσεις σήμερα: ", "Woof! Don't forget today: "]
const BIRTHDAY_AND := [
	"Γαβ! Έχω γενέθλια σήμερα! 🎂 Και μην ξεχάσεις: ",
	"Woof! It's my birthday! 🎂 And don't forget: ",
]
const COMING_SOON := [
	"Γαβ! Αυτή η ενότητα έρχεται πολύ σύντομα!",
	"Woof! This section is coming very soon!",
]
const PET_LINES := [
	["Γαβ! Μ' αρέσουν τα χάδια στην κοιλίτσα!", "Woof! I love belly rubs!"],
	["Μήπως έφερες καμία μπάλα;", "Did you happen to bring a ball?"],
	["Γαβ-γαβ! Έτοιμη για παιχνίδι!", "Woof-woof! Ready to play!"],
	["Χιχι, με γαργαλάς!", "Hee-hee, that tickles!"],
	["Λίγο πιο πίσω από το αυτί... α, εκεί ακριβώς!", "A bit behind the ear... oh, right there!"],
	["Μυρίζω λιχουδιά ή είναι η ιδέα μου;", "Do I smell a treat, or is it just me?"],
	["Η ουρίτσα μου κουνιέται σαν τρελή!", "My little tail is wagging like crazy!"],
	["Πρώτα το φαγητό, μετά η βόλτα. Συμφωνούμε;", "Food first, then walkies. Deal?"],
]

@onready var _sky: Control = %Sky
@onready var _safe_area: MarginContainer = %SafeArea
@onready var _body: GridContainer = %Body
@onready var _greek: Button = %GreekButton
@onready var _english: Button = %EnglishButton
@onready var _retro: Button = %RetroButton
@onready var _space: Button = %SpaceButton
@onready var _account: Button = %AccountButton
@onready var _sound: Button = %SoundButton
@onready var _music: Button = %MusicButton
@onready var _luna: BoxContainer = %Luna
@onready var _account_panel: Control = %AccountPanel
@onready var _buttons := {
	"games": %GamesButton, "calendar": %CalendarButton,
	"food": %FoodButton, "weather": %WeatherButton, "chat": %ChatButton,
}

var _last_pet := -1


func _ready() -> void:
	_greek.pressed.connect(_set_language.bind("el"))
	_english.pressed.connect(_set_language.bind("en"))
	_retro.pressed.connect(_set_theme.bind("retro"))
	_space.pressed.connect(_set_theme.bind("space"))
	_account.pressed.connect(_account_panel.open)
	_sound.pressed.connect(_toggle_sound)
	_show_sound()
	_music.pressed.connect(_toggle_music)
	_show_music()
	for section: String in SECTION_SCENES:
		_buttons[section].pressed.connect(_open_section.bind(section))
	_luna.petted.connect(_on_petted)
	_sky.luna = _luna
	resized.connect(_layout)

	# Autoload signals: methods (not lambdas) disconnect by themselves when this screen closes.
	LocalStore.language_changed.connect(_on_language_changed)
	LocalStore.theme_changed.connect(_on_theme_changed)
	Api.session_changed.connect(_on_session_changed)

	_apply_theme()
	_apply_texts()
	_layout()
	get_tree().quit_on_go_back = true  # the other screens turn this off
	_luna.say(_opening_line())
	Api.check_session()


func _opening_line() -> Callable:
	var today := LocalStore.todays_reminders()
	var birthday := today.any(func(item: Dictionary) -> bool: return item.builtin)
	var reminders := today.filter(func(item: Dictionary) -> bool: return not item.builtin)
	if reminders.is_empty():
		return UI.pick.bind(BIRTHDAY if birthday else WELCOME)
	return func() -> String:
		var items: Array[String] = []
		for item in reminders:
			items.append("%s (%s, %02d:%02d)" % [item.title,
					UI.pick(UI.CATEGORY_NAMES[item.category]).to_lower(), item.hour, item.minute])
		return UI.pick(BIRTHDAY_AND if birthday else REMINDERS) + ", ".join(items)


func _open_section(section: String) -> void:
	var path: String = SECTION_SCENES[section]
	if ResourceLoader.exists(path):
		get_tree().change_scene_to_file(path)
	else:
		_luna.say(UI.pick.bind(COMING_SOON))


func _on_petted() -> void:
	var pick := randi() % PET_LINES.size()
	if pick == _last_pet:
		pick = (pick + 1) % PET_LINES.size()
	_last_pet = pick
	_luna.say(UI.pick.bind(PET_LINES[pick]))


# ---------- Settings & layout ----------

func _set_language(language: String) -> void:
	LocalStore.language = language
	_apply_texts()  # keeps the toggle pressed when the same language is tapped again


func _set_theme(theme_name: String) -> void:
	LocalStore.theme = theme_name
	_apply_theme()


func _toggle_sound() -> void:
	LocalStore.sound = not LocalStore.sound
	AudioManager.play("click")  # heard only when it has just been turned on
	_show_sound()


func _show_sound() -> void:
	_sound.text = "🔊" if LocalStore.sound else "🔇"


func _toggle_music() -> void:
	LocalStore.music = not LocalStore.music
	_show_music()


func _show_music() -> void:
	_music.text = "🎵" if LocalStore.music else "🔇"


func _on_language_changed(_language: String) -> void:
	_apply_texts()
	_luna.refresh()


func _on_theme_changed(_theme: String) -> void:
	_apply_theme()


func _on_session_changed(_username: String) -> void:
	_apply_texts()


func _apply_texts() -> void:
	for key: String in _buttons:
		_buttons[key].text = UI.pick(BUTTON_TEXTS[key])
	_account.text = "👤 " + Api.username if Api.is_logged_in() else UI.pick(BUTTON_TEXTS["login"])
	_greek.button_pressed = LocalStore.language == "el"
	_english.button_pressed = LocalStore.language == "en"


func _apply_theme() -> void:
	theme = UI.build_theme()
	_retro.button_pressed = LocalStore.theme == "retro"
	_space.button_pressed = LocalStore.theme == "space"
	_luna.refresh()


func _layout() -> void:
	_body.columns = 2 if size.x > size.y else 1
	UI.apply_margins(_safe_area, size)

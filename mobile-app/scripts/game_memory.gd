extends "res://scripts/arcade_game.gd"
## "Luna Memory": find the pairs. Harder boards, faster play and fewer tries are worth more.

const PixelArt := preload("res://scripts/pixel_art.gd")
const SpaceArt := preload("res://scripts/space_art.gd")
const Card := preload("res://scripts/memory_card.gd")

const LEVELS := [
	{"name": ["Εύκολο", "Easy"], "pairs": 6, "portrait": 3, "landscape": 4, "worth": 1.0},
	{"name": ["Κανονικό", "Normal"], "pairs": 8, "portrait": 4, "landscape": 4, "worth": 1.5},
	{"name": ["Δύσκολο", "Hard"], "pairs": 12, "portrait": 4, "landscape": 6, "worth": 2.0},
]
# Luna as she looks inside the games: running, running with her helmet in space, in Frogger and
# in her ship against the invaders. Every board has all four.
const LUNAS := [
	{"art": "luna_stride", "helmet": false},
	{"art": "luna_stride", "helmet": true},
	{"art": "luna_front", "helmet": false},
	{"art": "ship", "helmet": false},
]
# The rest of a board is picked from these.
const ICONS := {
	"retro": ["bone", "sausage", "ufo", "rocket", "star", "ball", "heart", "paw", "biscuit"],
	"space": ["silver_bone", "capsule", "ufo", "rocket", "star", "planet", "heart", "paw", "crystal"],
}
const LOOK_SECONDS := 0.8  # how long two different cards stay open
const WIN_SECONDS := 0.6

var level := 0
var moves := 0
var seconds := 0.0
var matched := 0
var cards: Array[Card] = []
var _open: Array[Card] = []
var _wait := 0.0
var _final := 0  # set when the last pair is found
var _pictures: Array = []  # {texture, helmet}; the four Lunas come first
var _back_picture: Texture2D

@onready var _table: GridContainer = %Table
@onready var _levels: HBoxContainer = %Levels


func _ready() -> void:
	var skin := LocalStore.theme
	for luna: Dictionary in LUNAS:
		_pictures.append({"texture": PixelArt.texture(luna.art), "helmet": luna.helmet})
	for art: String in ICONS[skin]:
		var space_art: bool = SpaceArt.ART.has(art) and (skin == "space" or not PixelArt.ART.has(art))
		_pictures.append({"texture": SpaceArt.texture(art) if space_art else PixelArt.texture(art), "helmet": false})
	_back_picture = PixelArt.texture("paw")
	var group := ButtonGroup.new()
	for i in LEVELS.size():
		var button := Button.new()
		button.text = "%s\n%d" % [UI.pick(LEVELS[i].name), LEVELS[i].pairs * 2]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == level
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 64)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(choose.bind(i))
		_levels.add_child(button)
	super()


func game_id() -> String:
	return "memory"


func intro() -> Array:
	return ["Βρες όλα τα ζευγάρια!\nΓρήγορα και με λίγες κινήσεις = περισσότεροι πόντοι.",
			"Find all the pairs!\nBe quick and use few moves to score more."]


func score() -> int:
	return _final if _final > 0 else int(matched * 100 * LEVELS[level].worth)


func hud_extra() -> String:
	return UI.pick(["Κινήσεις %d", "Moves %d"]) % moves + " · %d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]


## A finished board is a win: the last pair's sound is enough.
func end_sound() -> String:
	return ""


func result_text() -> String:
	return UI.pick(["Τα βρήκες όλα!\nΚινήσεις: %d · Χρόνος: %d δευτ.\n", "You found them all!\nMoves: %d · Time: %d s\n"]) \
			% [moves, int(seconds)]


## The points for a finished board: each pair, plus what is left of the time and move allowances.
func total_points() -> int:
	var pairs: int = LEVELS[level].pairs
	var time_left := _left_over(pairs * 10 - seconds)
	var moves_left := _left_over(pairs * 3 - moves)
	return int((pairs * 100 + time_left * 10 + moves_left * 50) * LEVELS[level].worth)


func _left_over(value: float) -> int:
	return maxi(int(value), 0)


func choose(index: int) -> void:
	level = index
	if state == State.READY:  # after a game, the old score must stay until the next one starts
		_reset()


func layout_game() -> void:
	var wide := size.x > size.y
	_table.columns = LEVELS[level]["landscape" if wide else "portrait"]


func reset_game() -> void:
	moves = 0
	seconds = 0.0
	matched = 0
	_final = 0
	_wait = 0.0
	_open.clear()
	for card: Card in cards:
		_table.remove_child(card)
		card.queue_free()
	cards.clear()
	var deck: Array[int] = []
	var others: Array = range(LUNAS.size(), _pictures.size())
	others.shuffle()
	var choice: Array = range(LUNAS.size()) + others
	for i: int in LEVELS[level].pairs:
		deck.append_array([choice[i], choice[i]])
	deck.shuffle()
	for index: int in deck:
		var card := Card.new()
		card.picture = _pictures[index].texture
		card.helmet = _pictures[index].helmet
		card.back = _back_picture
		card.set_meta("face", index)
		card.tapped.connect(turn.bind(card))
		_table.add_child(card)
		cards.append(card)
	layout_game()


func turn(card: Card) -> void:
	if state != State.PLAYING or card.face_up or card.matched or _open.size() >= 2:
		return
	card.flip(true)
	AudioManager.play("click")
	_open.append(card)
	if _open.size() < 2:
		return
	moves += 1
	if _open[0].get_meta("face") != _open[1].get_meta("face"):
		_wait = LOOK_SECONDS
		return
	for found: Card in _open:
		found.mark_matched()
	_open.clear()
	matched += 1
	AudioManager.play("match")
	if matched == LEVELS[level].pairs:
		_final = total_points()
		_wait = WIN_SECONDS


func step(delta: float) -> bool:
	var won := _final > 0
	if not won:
		seconds += delta
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			if won:
				return false
			for card: Card in _open:
				card.flip(false)
			_open.clear()
	return true


func _show_panel(message: Array, button: Array, game_over := false) -> void:
	super(message, button, game_over)
	_levels.visible = state != State.PAUSED  # the level of a running game cannot change

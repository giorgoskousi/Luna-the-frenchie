extends "res://scripts/board_game.gd"
## Luna Frogger, with the website's rules: over the road and the river to the bowl.

const PixelArt := preload("res://scripts/pixel_art.gd")
const Cars := preload("res://scripts/frogger_cars.gd")
const CELL := 20.0  # one hop, and the height of a lane
const START_ROW := 9  # rows count from the top, where the bowl is (row 0)
const START_X := 152.0
const LUNA_WIDTH := 16.0
const LIVES := 3
const STEP_POINTS := 10
const BOWL_POINTS := 100
const SPEED_UP := 0.12  # added to the speed with every level
const TOP_SPEED := 2.2
const RESPAWN_AFTER := 0.9
# Speeds are units a second (negative goes left); `period` is from one to the next.
const LOGS := [
	{"row": 1, "speed": 28.0, "width": 68.0, "period": 126.0},
	{"row": 2, "speed": -36.0, "width": 84.0, "period": 148.0},
	{"row": 3, "speed": 24.0, "width": 64.0, "period": 112.0},
]
const TRAFFIC := [
	{"row": 5, "speed": -50.0, "width": 32.0, "period": 140.0},
	{"row": 6, "speed": 38.0, "width": 32.0, "period": 138.0},
	{"row": 7, "speed": -32.0, "width": 32.0, "period": 124.0},
	{"row": 8, "speed": 44.0, "width": 32.0, "period": 156.0},
]
const BOWLS := [40.0, 96.0, 150.0, 204.0, 260.0]
const MOVES := {KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1), KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0)}

var x := START_X
var row := START_ROW
var lives := LIVES
var level := 1
var bowl := 150.0
var _score := 0
var _best_row := START_ROW  # only new ground scores, so going back and forth earns nothing
var _shift := 0.0  # how far the lanes have moved, at speed 1
var _hop := 0.0
var _hurt := 0.0  # seconds left before she returns to the start
var _splash := false
var _popup := Vector2.ZERO
var _popup_age := 9.0
var _textures := {}
var _cars := Cars.textures(false)
var _cars_left := Cars.textures(true)  # for the lanes going left


func _ready() -> void:
	for art: String in ["luna_front", "bone"]:
		_textures[art] = PixelArt.texture(art)
	for direction: Array in [["Up", Vector2i(0, -1)], ["Down", Vector2i(0, 1)],
			["Left", Vector2i(-1, 0)], ["Right", Vector2i(1, 0)]]:
		get_node("%" + direction[0] + "Button").down.connect(move.bind(direction[1]))
	super()


func game_id() -> String:
	return "frogger"


func intro() -> Array:
	return ["Βοήθησε τη Luna να φτάσει στο μπολ της!\nΠρόσεχε τα οχήματα και πήδα πάνω στους κορμούς.",
			"Help Luna get to her bowl!\nDodge the traffic and hop on the logs."]


func score() -> int:
	return _score


func hud_extra() -> String:
	return "%s · %s" % [UI.pick(["Επίπεδο %d", "Level %d"]) % level, "♥".repeat(lives)]


func layout_game() -> void:
	super()
	_left_pad.hide()
	_right_pad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if _body.vertical \
			else Control.SIZE_SHRINK_END


func reset_game() -> void:
	_score = 0
	lives = LIVES
	level = 1
	_shift = 0.0
	_hurt = 0.0
	_popup_age = 9.0
	_best_row = START_ROW
	bowl = BOWLS.pick_random()
	_to_start()


func _to_start() -> void:
	x = START_X
	row = START_ROW
	_hop = 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and MOVES.has(event.keycode):
		move(MOVES[event.keycode])


## One hop for each press.
func move(direction: Vector2i) -> void:
	if state != State.PLAYING or _hurt > 0.0:
		return
	var new_row := clampi(row + direction.y, 0, START_ROW)
	var new_x := clampf(x + direction.x * CELL, 0.0, WORLD.x - LUNA_WIDTH)
	if new_row == row and new_x == x:
		return
	row = new_row
	x = new_x
	_hop = 0.12
	AudioManager.play("jump")
	if row < _best_row:
		_score += STEP_POINTS
		_best_row = row
		_update_hud()


## The left edge of everything in a lane.
func positions(lane: Dictionary) -> Array[float]:
	var count := ceili((WORLD.x + lane.width) / lane.period)
	var span: float = count * lane.period
	var result: Array[float] = []
	for i in count:
		result.append(fposmod(i * lane.period + _shift * lane.speed, span) - lane.width)
	return result


func _pace() -> float:
	return minf(TOP_SPEED, 1.0 + (level - 1) * SPEED_UP)


func _lose_life(splash: bool) -> void:
	lives -= 1
	AudioManager.play("hit")
	_hurt = RESPAWN_AFTER
	_splash = splash


func step(delta: float) -> bool:
	_shift += _pace() * delta
	_hop = maxf(0.0, _hop - delta)
	_popup_age += delta

	if _hurt > 0.0:
		_hurt -= delta
		if _hurt > 0.0:
			return true
		if lives == 0:
			return false
		_to_start()
		return true

	var middle := x + LUNA_WIDTH / 2.0
	for lane: Dictionary in LOGS:
		if lane.row != row:
			continue
		var on_log := positions(lane).any(func(left: float) -> bool:
			return middle >= left - 3.0 and middle <= left + lane.width + 3.0)
		if not on_log:
			_lose_life(true)
		else:
			x += lane.speed * _pace() * delta
			if middle < 0.0 or middle > WORLD.x:  # carried off the screen
				_lose_life(true)
		return true

	for lane: Dictionary in TRAFFIC:
		if lane.row == row and positions(lane).any(func(left: float) -> bool:
				return x + 13.0 > left + 2.0 and x + 3.0 < left + lane.width - 2.0):
			_lose_life(false)

	if row == 0 and absf(x + LUNA_WIDTH / 2.0 - (bowl + 10.0)) < 16.0:
		_score += BOWL_POINTS
		AudioManager.play("pickup")
		_popup = Vector2(bowl + 10.0, 26.0)
		_popup_age = 0.0
		level += 1
		var others := BOWLS.filter(func(place: float) -> bool: return place != bowl)
		bowl = others.pick_random()
		_best_row = START_ROW
		_to_start()
	return true


func draw_world() -> void:
	# The bank with the bowl, the river, the middle bank, the road and the park at home.
	rect(Color("93cf74"), 0, 0, WORLD.x, CELL)
	rect(Color("3f9fd4"), 0, CELL, WORLD.x, CELL * 3)
	rect(Color("6cb35c"), 0, CELL * 4, WORLD.x, CELL)
	rect(Color("4a4d5e"), 0, CELL * 5, WORLD.x, CELL * 4)
	rect(Color("6cb35c"), 0, CELL * 9, WORLD.x, CELL)
	for left in range(0, 320, 32):
		for line: int in [1, 2, 3]:
			rect(Color("8ecfe3"), fposmod(left + _shift * 8.0 + line * 11, WORLD.x - 8), CELL * line + 4, 8, 2)
		rect(Color("93cf74"), left + 4, CELL * 4 + 4, 6, 3)
		rect(Color("93cf74"), left + 18, CELL * 9 + 12, 6, 3)

	_board.draw_texture(_textures["bone"], Vector2(bowl - 1, 3))
	_board.draw_texture(_textures["bone"], Vector2(bowl + 7, 5))
	rect(Color("15100f"), bowl - 2, 10, 24, 9)
	rect(Color("ff7a59"), bowl - 1, 11, 22, 4)
	rect(Color("f4633f"), bowl + 1, 15, 18, 3)
	rect(Color("ffffff"), bowl + 7, 13, 6, 2)

	# Logs and vehicles are cut at the edges, so that they do not draw outside the board.
	var field := Rect2(Vector2.ZERO, WORLD)
	for lane: Dictionary in LOGS:
		var y: float = lane.row * CELL + 3
		for left in positions(lane):
			for part: Array in [[Color("15100f"), Rect2(left, y, lane.width, 14)],
					[Color("a87c4f"), Rect2(left + 1, y + 1, lane.width - 2, 12)],
					[Color("6b4a2b"), Rect2(left + 8, y + 4, lane.width - 24, 1)],
					[Color("6b4a2b"), Rect2(left + 14, y + 9, lane.width - 26, 1)],
					[Color("e0b483"), Rect2(left + lane.width - 7, y + 2, 5, 10)]]:
				var visible_part := field.intersection(part[1])
				if visible_part.has_area():
					_board.draw_rect(visible_part, part[0])

	for number in TRAFFIC.size():
		var lane: Dictionary = TRAFFIC[number]
		var cars := _cars_left if lane.speed < 0 else _cars  # facing the way it drives
		var lefts := positions(lane)
		for i in lefts.size():
			# Each car keeps its colour, and neighbouring lanes differ.
			var picture: Texture2D = cars[(number * 2 + i) % cars.size()]
			var y: float = lane.row * CELL + floorf((CELL - picture.get_height()) / 2.0)
			var seen := field.intersection(Rect2(roundf(lefts[i]), y, lane.width, picture.get_height()))
			if seen.has_area():
				var source := Rect2(seen.position - Vector2(roundf(lefts[i]), y), seen.size)
				_board.draw_texture_rect_region(picture, seen, source)

	var at := Vector2(roundf(x), row * CELL + 2 - (3 if _hop > 0.0 else 0))
	if _hurt <= 0.0:
		_board.draw_texture(_textures["luna_front"], at)
	else:  # a splash, or stars
		for offset: Vector2 in [Vector2(0, 0), Vector2(12, 0), Vector2(6, 6), Vector2(0, 12), Vector2(12, 12)]:
			_board.draw_rect(Rect2(at + offset, Vector2(4, 4)), Color("c9ebf3") if _splash else Color("ffd54a"))


func draw_texts() -> void:
	if _popup_age < 0.9:
		world_text("+%d!" % BOWL_POINTS, _popup + Vector2(0, _popup_age * 14.0), Color("ffd54a"))

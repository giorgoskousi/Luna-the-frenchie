extends "res://scripts/board_game.gd"
## "Luna Catch!": Luna runs left and right and catches falling treats. Three traps and it is over.

const PixelArt := preload("res://scripts/pixel_art.gd")
const SpaceArt := preload("res://scripts/space_art.gd")
const Treats := preload("res://scripts/treats.gd")

const FIELD := Vector2(220, 260)  # the same in portrait and landscape
const GROUND := 244.0
const LUNA_SIZE := Vector2(26, 20)
const LUNA_SPEED := 170.0  # with the buttons
const DRAG_SPEED := 420.0
const START_FALL := 70.0
const MAX_FALL := 190.0
const LIVES := 3
const SAFE_AFTER_HIT := 1.2
const MAX_SCORE := 50000  # the server's limit
const TRAPS := {"retro": ["pepper", "lemon"], "space": ["mini_meteor", "mini_meteor_flare"]}

var luna_x := FIELD.x / 2.0  # her middle
var lives := LIVES
var items: Array[Dictionary] = []  # {art, at (top middle), points, color}; a trap has no points
var _score := 0
var _time := 0.0
var _spawn_in := 0.0
var _safe_until := 0.0
var _facing := 1.0
var _moving := false
var _drag := -1  # the finger on the board
var _target := 0.0
var _popups: Array[Dictionary] = []  # {text, at, color, left}
var _textures := {}
var _space := false

@onready var _left: Control = %LeftPad
@onready var _right: Control = %RightPad


func _ready() -> void:
	_space = LocalStore.theme == "space"
	var skin := "space" if _space else "retro"
	for art: String in ["luna_stride", "luna_gather"]:
		_textures[art] = PixelArt.texture(art)
	var arts: Array = TRAPS[skin].duplicate()
	for kind: String in Treats.TREATS:
		arts.append(Treats.TREATS[kind][skin])
	for art: String in arts:
		_textures[art] = SpaceArt.texture(art) if _space else PixelArt.texture(art)
	super()


func world_size() -> Vector2:
	return FIELD


func game_id() -> String:
	return "catch"


func intro() -> Array:
	var traps := ["μετεωρίτες", "meteors"] if _space else ["πιπεριές και λεμόνια", "peppers and lemons"]
	return ["Πιάσε τις λιχουδιές! Σύρε το δάχτυλο ή πάτα ◀ ▶.\nΠρόσεχε: %s κοστίζουν ζωή." % traps[0],
			"Catch the treats! Drag or press ◀ ▶.\nWatch out: %s cost a life." % traps[1]]


func score() -> int:
	return _score


func hud_extra() -> String:
	return "♥".repeat(lives)


func layout_game() -> void:
	super()
	var wide := size.x > size.y
	for pad: Control in [_left_pad, _right_pad]:
		pad.custom_minimum_size = Vector2(120, 150) if wide else Vector2(150, 96)
		pad.size_flags_horizontal = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	_drag = -1


func reset_game() -> void:
	_score = 0
	lives = LIVES
	luna_x = FIELD.x / 2.0
	items.clear()
	_popups.clear()
	_time = 0.0
	_spawn_in = 0.4
	_safe_until = 0.0
	_drag = -1
	_moving = false


func _input(event: InputEvent) -> void:
	if state != State.PLAYING:
		_drag = -1
		return
	var finger := -1
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger = event.index
	elif (event is InputEventMouseButton or event is InputEventMouseMotion) \
			and event.device != InputEvent.DEVICE_ID_EMULATION:  # a real mouse, on a computer
		finger = 100
	else:
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if not event.pressed:
			if finger == _drag:
				_drag = -1
			return
		if _drag != -1 or not _board.get_global_rect().has_point(event.position):
			return
		_drag = finger
	if finger == _drag:
		_target = (event.position.x - _board.global_position.x - _origin.x) / _zoom


# ---------- Simulation ----------

func fall_speed() -> float:
	return minf(START_FALL + _score * 0.08, MAX_FALL)


func step(delta: float) -> bool:
	_time += delta
	_move_luna(delta)
	_spawn_in -= delta
	if _spawn_in <= 0.0:
		_spawn()
	var reach := Rect2(luna_x - LUNA_SIZE.x / 2.0, GROUND - LUNA_SIZE.y, LUNA_SIZE.x, 14.0)
	for i in range(items.size() - 1, -1, -1):
		var item := items[i]
		item.at.y += fall_speed() * delta
		if reach.intersects(_box(item)):
			if item.points > 0:
				_score = mini(_score + item.points, MAX_SCORE)
				AudioManager.play("pickup")
				_popups.append({"text": "+%d" % item.points, "at": item.at, "color": item.color, "left": 0.7})
				items.remove_at(i)
			elif _time >= _safe_until:
				lives -= 1
				AudioManager.play("hit")
				_safe_until = _time + SAFE_AFTER_HIT
				_popups.append({"text": "-♥", "at": item.at, "color": Color("ff5252"), "left": 0.7})
				items.remove_at(i)
		elif item.at.y > FIELD.y:
			items.remove_at(i)
	for i in range(_popups.size() - 1, -1, -1):
		_popups[i].left -= delta
		_popups[i].at.y -= 30.0 * delta
		if _popups[i].left <= 0.0:
			_popups.remove_at(i)
	return lives > 0


func _move_luna(delta: float) -> void:
	var before := luna_x
	var direction := float(_right.held) - float(_left.held)
	if Input.is_physical_key_pressed(KEY_RIGHT):
		direction = 1.0
	elif Input.is_physical_key_pressed(KEY_LEFT):
		direction = -1.0
	if direction != 0.0:
		luna_x += direction * LUNA_SPEED * delta
	elif _drag != -1:
		luna_x = move_toward(luna_x, _target, DRAG_SPEED * delta)
	luna_x = clampf(luna_x, LUNA_SIZE.x / 2.0, FIELD.x - LUNA_SIZE.x / 2.0)
	_moving = not is_equal_approx(before, luna_x)
	if _moving:
		_facing = signf(luna_x - before)


func _spawn() -> void:
	var harder := (fall_speed() - START_FALL) / (MAX_FALL - START_FALL)  # 0 to 1
	_spawn_in = lerpf(0.95, 0.5, harder)
	var skin := "space" if _space else "retro"
	var at := Vector2(randf_range(10.0, FIELD.x - 10.0), -16.0)
	if randf() < lerpf(0.28, 0.42, harder):
		items.append({"art": TRAPS[skin].pick_random(), "at": at, "points": 0, "color": Color.WHITE})
	else:
		var treat: Dictionary = Treats.TREATS[Treats.TREATS.keys().pick_random()]
		items.append({"art": treat[skin], "at": at, "points": treat.points, "color": Color(treat.color)})


func _box(item: Dictionary) -> Rect2:
	var size_of: Vector2 = _textures[item.art].get_size()
	var box := Rect2(item.at - Vector2(size_of.x / 2.0, 0), size_of)
	return box.grow(-2.0) if item.points == 0 else box  # near misses go the player's way


# ---------- Drawing ----------

func draw_world() -> void:
	var back := Color("070718", 0.75) if _space else Color("ffffff", 0.35)
	rect(back, 0, 0, FIELD.x, FIELD.y)
	rect(Color("a3a9bd") if _space else Color("7cc466"), 0, GROUND, FIELD.x, FIELD.y - GROUND)
	rect(Color("d8dce8") if _space else Color("a5dd7f"), 0, GROUND, FIELD.x, 2)
	for item: Dictionary in items:
		var texture: Texture2D = _textures[item.art]
		_board.draw_texture(texture, item.at - Vector2(texture.get_width() / 2.0, 0))
	_draw_luna()


func _draw_luna() -> void:
	if _time < _safe_until and int(_time * 10.0) % 2 == 0:  # she blinks after a hit
		return
	var stride := "luna_gather" if _moving and int(_time * 10.0) % 2 == 0 else "luna_stride"
	var corner := Vector2(luna_x - LUNA_SIZE.x / 2.0, GROUND - LUNA_SIZE.y)
	# A negative width mirrors the picture; the position stays its left edge.
	_board.draw_texture_rect(_textures[stride], Rect2(corner, Vector2(LUNA_SIZE.x * _facing, LUNA_SIZE.y)), false)
	if _space:
		var head := Vector2(luna_x + 7.0 * _facing, GROUND - 13.0)
		_board.draw_circle(head, 11.0, Color(0.4, 0.85, 1.0, 0.18))
		_board.draw_arc(head, 11.0, 0.0, TAU, 32, Color("7dd3fc"), 1.0)


func draw_texts() -> void:
	for popup: Dictionary in _popups:
		world_text(popup.text, popup.at, popup.color)

extends "res://scripts/board_game.gd"
## Space Luna against the invaders, with the website's rules plus four shields.

const PixelArt := preload("res://scripts/pixel_art.gd")
const SHIP_Y := 176.0
const SHIP_SPEED := 150.0
const SHOT_SPEED := 260.0
const SHOT_PAUSE := 0.38
const BOMB_SPEED := 85.0
const COLUMNS := 8
const ROWS := 4
const SPACING_X := 26.0
const SPACING_Y := 18.0
const ROW_POINTS := [30, 20, 10, 10]
const ALIENS := ["alien_violet", "alien_green", "alien_orange"]
const BONE_POINTS := 100
const BONE_EVERY := 14.0
const LIVES := 3
const SAFE_AFTER_HIT := 1.6
const SHIELD_Y := 156.0
const SHIELD_CELL := 3.0
const SHIELD := ["..######..", ".########.", "##########", "###....###"]

var ship_x := 0.0
var lives := LIVES
var wave := 1
var fleet: Array[Dictionary] = []
var shots: Array[Vector2] = []
var bombs: Array[Vector2] = []
var blocks: Array[Rect2] = []  # what is left of the shields
var _score := 0
var _time := 0.0
var _cooldown := 0.0
var _safe_until := 0.0
var _direction := 1.0
var _bomb_in := 1.5
var _bone_x := INF  # INF: no golden bone on screen
var _bone_in := BONE_EVERY
var _drag := -1  # the finger on the board
var _target := 0.0
var _textures := {}

@onready var _left: Control = %LeftButton
@onready var _right: Control = %RightButton
@onready var _fire: Control = %FireButton


func _ready() -> void:
	for art: String in ALIENS + ["ship", "gold_bone"]:
		_textures[art] = PixelArt.texture(art)
	super()


func game_id() -> String:
	return "space"


func intro() -> Array:
	return ["Υπερασπίσου τον γαλαξία με τη Luna!\nΤο χρυσό κόκαλο δίνει 100 πόντους.",
			"Defend the galaxy with Luna!\nThe golden bone is worth 100."]


func score() -> int:
	return _score


func hud_extra() -> String:
	return "%s · %s" % [UI.pick(["Κύμα %d", "Wave %d"]) % wave, "♥".repeat(lives)]


func layout_game() -> void:
	super()
	_left_pad.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN \
			if _body.vertical else Control.SIZE_SHRINK_BEGIN
	_right_pad.size_flags_horizontal = Control.SIZE_SHRINK_END
	_drag = -1


func reset_game() -> void:
	_score = 0
	lives = LIVES
	wave = 1
	_time = 0.0
	_cooldown = 0.0
	_safe_until = 0.0
	_bone_x = INF
	_bone_in = BONE_EVERY
	_drag = -1
	ship_x = (WORLD.x - _textures["ship"].get_width()) / 2.0
	_new_wave()


func _new_wave() -> void:
	var top := 22.0 + mini(wave - 1, 4) * 8.0  # later waves start lower
	fleet.clear()
	for line in ROWS:
		for column in COLUMNS:
			fleet.append({
				"x": 30.0 + column * SPACING_X,
				"y": top + line * SPACING_Y,
				"art": ALIENS[mini(line, ALIENS.size() - 1)],
				"points": ROW_POINTS[line],
			})
	_direction = 1.0
	_bomb_in = 1.5
	shots.clear()
	bombs.clear()
	blocks.clear()
	for left: float in [34.0, 108.0, 182.0, 256.0]:
		for line in SHIELD.size():
			for column in SHIELD[line].length():
				if SHIELD[line][column] == "#":
					blocks.append(Rect2(left + column * SHIELD_CELL, SHIELD_Y + line * SHIELD_CELL,
							SHIELD_CELL, SHIELD_CELL))


func _rect_of(alien: Dictionary) -> Rect2:
	return Rect2(Vector2(alien.x, alien.y), _textures[alien.art].get_size())


## Removes the shield blocks touching `area`; true if there were any.
func _hit_shield(area: Rect2) -> bool:
	var hit := false
	for i in range(blocks.size() - 1, -1, -1):
		if blocks[i].intersects(area):
			blocks.remove_at(i)
			hit = true
	return hit


# ---------- Controls ----------

## Dragging a finger on the board steers and shoots, as on the website.
func _input(event: InputEvent) -> void:
	if state != State.PLAYING:
		_drag = -1
		return
	var finger := -1
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger = event.index
	elif (event is InputEventMouseButton or event is InputEventMouseMotion) \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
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

func step(delta: float) -> bool:
	_time += delta
	_move_ship(delta)

	_cooldown -= delta
	var firing: bool = _fire.held or _drag != -1 or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP)
	if firing and _cooldown <= 0.0:
		shots.append(Vector2(ship_x + _textures["ship"].get_width() / 2.0 - 1.0, SHIP_Y - 4.0))
		_cooldown = SHOT_PAUSE
		AudioManager.play("shoot")

	_move_fleet(delta)
	_bomb_in -= delta
	if _bomb_in <= 0.0:
		_drop_bomb()

	_bone_in -= delta
	if _bone_in <= 0.0:
		_bone_x = -_textures["gold_bone"].get_width()
		_bone_in = BONE_EVERY
	if _bone_x != INF:
		_bone_x += 55.0 * delta
		if _bone_x > WORLD.x:
			_bone_x = INF

	_move_shots(delta)
	_move_bombs(delta)
	for alien in fleet:  # invaders wear the shields away as they pass
		_hit_shield(_rect_of(alien))

	if fleet.is_empty():
		wave += 1
		_new_wave()
	var landed := fleet.any(func(alien: Dictionary) -> bool: return _rect_of(alien).end.y >= SHIP_Y)
	return lives > 0 and not landed


func _move_ship(delta: float) -> void:
	var width: float = _textures["ship"].get_width()
	var direction := 0.0
	if _left.held or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		direction -= 1.0
	if _right.held or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		direction += 1.0
	if direction == 0.0 and _drag != -1:
		var distance := _target - width / 2.0 - ship_x
		direction = 0.0 if absf(distance) < 2.0 else signf(distance)
	ship_x = clampf(ship_x + direction * SHIP_SPEED * delta, 2.0, WORLD.x - width - 2.0)


func _move_fleet(delta: float) -> void:
	# Faster with every wave, and as fewer aliens are left.
	var missing := 1.0 - float(fleet.size()) / (COLUMNS * ROWS)
	var move := _direction * (10.0 + wave * 3.0 + missing * 45.0) * delta
	var at_edge := fleet.any(func(alien: Dictionary) -> bool:
		var area := _rect_of(alien)
		return area.position.x + move < 4.0 or area.end.x + move > WORLD.x - 4.0)
	if at_edge:
		_direction *= -1.0
	for alien in fleet:
		if at_edge:
			alien.y += 7.0
		else:
			alien.x += move


func _drop_bomb() -> void:
	# Only the lowest alien of a column has a clear view.
	var front := {}
	for alien in fleet:
		var column := roundi(alien.x / SPACING_X)
		if not front.has(column) or front[column].y < alien.y:
			front[column] = alien
	if not front.is_empty():
		var area := _rect_of(front.values().pick_random())
		bombs.append(Vector2(area.get_center().x - 1.0, area.end.y))
	_bomb_in = maxf(0.45, 1.5 - wave * 0.15) * randf_range(0.6, 1.4)


func _move_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		shots[i].y -= SHOT_SPEED * delta
		var flying := Rect2(shots[i], Vector2(2, 6))
		if _bone_x != INF and flying.intersects(Rect2(Vector2(_bone_x, 8), _textures["gold_bone"].get_size())):
			_score += BONE_POINTS
			AudioManager.play("pickup")
			_bone_x = INF
			shots.remove_at(i)
			continue
		var gone := _hit_shield(flying) or shots[i].y <= -6.0
		for j in fleet.size():
			if not gone and flying.intersects(_rect_of(fleet[j])):
				_score += fleet[j].points
				AudioManager.play("hit")
				fleet.remove_at(j)
				gone = true
				break
		if gone:
			shots.remove_at(i)


func _move_bombs(delta: float) -> void:
	# Smaller than the drawing, so near misses go the player's way.
	var ship: Vector2 = _textures["ship"].get_size()
	var body := Rect2(ship_x + 4.0, SHIP_Y + 3.0, ship.x - 8.0, ship.y - 5.0)
	for i in range(bombs.size() - 1, -1, -1):
		bombs[i].y += BOMB_SPEED * delta
		var falling := Rect2(bombs[i], Vector2(2, 5))
		var gone := _hit_shield(falling) or bombs[i].y >= WORLD.y
		if not gone and _time >= _safe_until and falling.intersects(body):
			lives -= 1
			AudioManager.play("hit")
			_safe_until = _time + SAFE_AFTER_HIT
			gone = true
		if gone:
			bombs.remove_at(i)


func draw_world() -> void:
	rect(Color("0b0b23"), 0, 0, WORLD.x, WORLD.y)
	for i in 60:
		var speed := 4.0 + (i % 3) * 6.0
		rect(Color.WHITE if speed > 10 else Color("8b8fc7"), (i * 83) % 320, fposmod(i * 47 + _time * speed, 199.0), 1, 1)
	for alien in fleet:
		_board.draw_texture(_textures[alien.art], Vector2(alien.x, alien.y).round())
	if _bone_x != INF:
		# Only the part that is inside the board.
		var picture: Texture2D = _textures["gold_bone"]
		var seen := Rect2(Vector2.ZERO, WORLD).intersection(Rect2(roundf(_bone_x), 8, picture.get_width(), picture.get_height()))
		if seen.has_area():
			_board.draw_texture_rect_region(picture, seen, Rect2(seen.position - Vector2(roundf(_bone_x), 8), seen.size))
	for block in blocks:
		_board.draw_rect(block, Color("63f58b"))
	for shot in shots:
		rect(Color("7de9ff"), shot.x, shot.y, 2, 6)
	for bomb in bombs:
		rect(Color("ff5ea8"), bomb.x, bomb.y, 2, 5)
	# Blinks while she cannot be hit again.
	if _time >= _safe_until or int(_time * 10.0) % 2 == 0:
		_board.draw_texture(_textures["ship"], Vector2(roundf(ship_x), SHIP_Y))

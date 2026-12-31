extends "res://scripts/arcade_game.gd"
## "Run, Luna!": an endless runner. Retro and Space play exactly alike; only the pictures differ.

const PixelArt := preload("res://scripts/pixel_art.gd")
const SkyArt := preload("res://scripts/sky.gd")
const SpaceArt := preload("res://scripts/space_art.gd")
const Treats := preload("res://scripts/treats.gd")

# World units, as on the website's 320 x 200 canvas.
const VIEW_WIDTH := 320.0
const GROUND := 160.0
const LUNA_X := 34.0
const START_SPEED := 115.0
const MAX_SPEED := 270.0
const ACCELERATION := 2.6
const POINTS_PER_UNIT := 0.1
const AIR_TIME := 2.0 * 310.0 / 950.0
const AIR_CHANCE := 0.7  # a treat above an obstacle, collected with a jump
const GROUND_CHANCE := 0.85  # treats between two obstacles, collected while running
const GROUND_SPACING := 24.0
# Everything that matters to the game is here once; "retro" and "space" only name pictures.
# A hitbox is measured from the obstacle's left edge and from the ground (up is negative), and is
# smaller than the picture, so near misses go the player's way. "lift": how high the picture flies.
const OBSTACLES := {
	"low": {"width": 14.0, "hitbox": Rect2(3, -11, 8, 11), "lift": 0.0,
			"retro": ["cone"], "space": ["moon_rock"]},
	"medium": {"width": 18.0, "hitbox": Rect2(2, -16, 14, 16), "lift": 0.0,
			"retro": ["fence"], "space": ["crystal"]},
	# She can run under it (her head reaches 16) or jump clean over it (her jump reaches 48).
	"air": {"width": 18.0, "hitbox": Rect2(3, -30, 12, 8), "lift": 21.0,
			"retro": ["bird", "bird_flap"], "space": ["ufo", "ufo_blink"]},
}
const TREATS := Treats.TREATS
const WIDEST_TREAT := 14.0
const FLICKER_SECONDS := 0.15

@onready var _view: SubViewport = %View
@onready var _items: Node2D = %Items
@onready var _luna: CharacterBody2D = %LunaBody
@onready var _touch: Control = %TouchArea
@onready var _jump: Button = %JumpButton

var _speed := START_SPEED
var _distance := 0.0
var _treat_points := 0
var _next_obstacle := 200.0
var _view_width := VIEW_WIDTH
var _zoom := 1.0
var _origin := Vector2.ZERO  # where the world's (0, 0) is on screen
var _popup: Label
var _textures := {}
var _space := false
var _flicker := 0.0


func _ready() -> void:
	_space = LocalStore.theme == "space"
	var skin := "space" if _space else "retro"
	for kind: String in OBSTACLES:
		for art: String in OBSTACLES[kind][skin]:
			_textures[art] = _load_art(art)
	for kind: String in TREATS:
		var art: String = TREATS[kind][skin]
		_textures[art] = _load_art(art)
	_luna.helmet = _space
	_touch.gui_input.connect(_on_touch)
	_jump.button_down.connect(_press)
	_jump.button_up.connect(_release)
	_jump.set_meta(AudioManager.SILENT, true)  # the jump itself is heard
	_jump.text = UI.pick(["⬆ Άλμα", "⬆ Jump"])
	super()


func _load_art(art: String) -> ImageTexture:
	return SpaceArt.texture(art) if _space else PixelArt.texture(art)


func game_id() -> String:
	return "runner"


func intro() -> Array:
	var flying := ["UFO", "UFOs"] if _space else ["πουλάκια", "birds"]
	return ["Πήδα τα εμπόδια, κρατώντας πατημένο για πιο ψηλά!\nΤα %s τα περνάς από κάτω ή από πάνω." % flying[0],
			"Jump the obstacles, holding for a higher jump!\nRun under the %s or jump over them." % flying[1]]


# ---------- Controls ----------

func _on_touch(event: InputEvent) -> void:
	# Android touches arrive as mouse clicks too.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press()
		else:
			_release()


func _unhandled_key_input(event: InputEvent) -> void:  # keyboard, for testing on a computer
	if event.keycode in [KEY_SPACE, KEY_UP] and not event.echo:
		if event.pressed:
			_press()
		else:
			_release()


func _press() -> void:
	if state == State.PLAYING:
		_luna.press()


func _release() -> void:
	if state == State.PLAYING:
		_luna.release()


func score() -> int:
	return int(_distance * POINTS_PER_UNIT) + _treat_points


func reset_game() -> void:
	_speed = START_SPEED
	_distance = 0.0
	_treat_points = 0
	_next_obstacle = 200.0
	for item in _items.get_children():
		_items.remove_child(item)
		item.queue_free()
	if _popup:
		_popup.queue_free()
		_popup = null
	_luna.reset(Vector2(LUNA_X, GROUND))
	# Something to collect before the first obstacle arrives.
	_add_ground_treats(80.0, VIEW_WIDTH + 210.0)


# ---------- Simulation ----------

func step(delta: float) -> bool:
	_speed = minf(MAX_SPEED, _speed + ACCELERATION * delta)
	var moved := _speed * delta
	_distance += moved
	_luna.step(delta)
	_luna.set_stride(_distance)

	_next_obstacle -= moved
	_flicker += delta
	if _next_obstacle <= 0.0:
		_spawn_obstacle()
	for item: Area2D in _items.get_children():
		item.position.x -= moved
		if item.has_meta("frames"):
			var frames: Array[Texture2D] = item.get_meta("frames")
			(item.get_child(0) as Sprite2D).texture = frames[int(_flicker / FLICKER_SECONDS) % 2]
		if item.position.x < -40.0:
			item.queue_free()
	queue_redraw()
	return true  # a crash is reported by the obstacle's own signal


## Half a jump's length, plus a little: nothing on the ground this close to an obstacle.
func _clearance() -> float:
	return _speed * AIR_TIME / 2.0 + 8.0


func _spawn_obstacle() -> void:
	var kind: String = OBSTACLES.keys().pick_random()
	var x := _view_width + 10.0
	var width: float = OBSTACLES[kind].width
	_add_obstacle(kind, x)
	# Always leave room to land and react, however fast it gets.
	_next_obstacle = width + _speed * (AIR_TIME + 0.3) + randf() * _speed * 0.9
	if randf() < AIR_CHANCE:
		var treat: String = TREATS.keys().pick_random()
		_add_treat(treat, Vector2(x + (width - TREATS[treat].size.x) / 2.0, GROUND - 42.0 - randf() * 16.0))
	_add_ground_treats(x + width, x + _next_obstacle)


func _add_ground_treats(from: float, to: float) -> void:
	var start := from + _clearance()
	var room := to - _clearance() - WIDEST_TREAT - start
	if room < 0.0 or randf() >= GROUND_CHANCE:
		return
	var count := mini(randi_range(1, 2), 1 + floori(room / GROUND_SPACING))
	var first := start + randf() * (room - (count - 1) * GROUND_SPACING)
	for i in count:
		var treat: String = TREATS.keys().pick_random()
		_add_treat(treat, Vector2(first + i * GROUND_SPACING, GROUND - TREATS[treat].size.y))


## `x` is its left edge.
func _add_obstacle(kind: String, x: float) -> void:
	var info: Dictionary = OBSTACLES[kind]
	var frames: Array[Texture2D] = []
	for art: String in info["space" if _space else "retro"]:
		frames.append(_textures[art])
	var picture := frames[0].get_size()
	var offset := Vector2((info.width - picture.x) / 2.0, -picture.y - info.lift)
	var area := _add_item(kind, Vector2(x, GROUND), frames[0], offset, info.hitbox, 0)
	if frames.size() > 1:
		area.set_meta("frames", frames)


## `at` is the top left corner of its hitbox; the picture stands on the bottom of it.
func _add_treat(kind: String, at: Vector2) -> void:
	var info: Dictionary = TREATS[kind]
	var texture: Texture2D = _textures[info["space" if _space else "retro"]]
	var box: Vector2 = info.size
	var offset := Vector2((box.x - texture.get_width()) / 2.0, box.y - texture.get_height())
	_add_item(kind, at, texture, offset, Rect2(Vector2.ZERO, box), info.points)


## An obstacle (no points) or a treat. The picture and hitbox are placed relative to `at`.
func _add_item(kind: String, at: Vector2, texture: Texture2D, offset: Vector2, hitbox: Rect2, points: int) -> Area2D:
	var area := Area2D.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2  # Luna only
	area.set_meta("points", points)
	area.set_meta("kind", kind)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = offset
	area.add_child(sprite)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = hitbox.size
	shape.shape = rect
	shape.position = hitbox.get_center()
	area.add_child(shape)
	area.body_entered.connect(_on_item_touched.bind(area))
	_items.add_child(area)
	return area


func _on_item_touched(_body: Node2D, area: Area2D) -> void:
	if state != State.PLAYING or area.is_queued_for_deletion():
		return
	var points: int = area.get_meta("points")
	if points == 0:
		AudioManager.play("hit")
		finish_game()
		return
	_treat_points += points
	AudioManager.play("pickup")
	_show_points(points, Color(TREATS[area.get_meta("kind")].color))
	area.queue_free()


## "+25!" floating up from over her head. Only the newest shows, so two never overlap.
func _show_points(points: int, color: Color) -> void:
	if _popup:
		_popup.queue_free()
	var label := Label.new()
	label.text = "+%d!" % points
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("15100f"))
	label.add_theme_constant_override("outline_size", 8)
	label.position = _origin + (_luna.position + Vector2(8, -38)) * _zoom
	add_child(label)
	move_child(label, _overlay.get_index())  # under the panel
	_popup = label
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 40.0, 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.hide)


# ---------- Looks ----------

## Fits the world to the screen: 320 units wide at least, the ground low enough for thumbs.
## Only the picture is zoomed: physics bodies must not be scaled.
func layout_game() -> void:
	var zoom := minf(size.x / VIEW_WIDTH, size.y / 230.0)
	_view_width = size.x / zoom
	_zoom = zoom
	var ground_y := size.y * (0.7 if size.y > size.x else 0.8)
	_origin = Vector2(0.0, ground_y - GROUND * zoom)
	_view.canvas_transform = Transform2D(Vector2(zoom, 0), Vector2(0, zoom), _origin)


## Sky and ground, behind everything, to the edges of the screen.
func _draw() -> void:
	var zoom := _zoom
	var ground_y := _origin.y + GROUND * zoom
	if _space:
		draw_rect(Rect2(Vector2.ZERO, size), Color("070718"))
		UI.draw_stars(self)
		SkyArt.moon(self, ground_y - 2 * zoom, size, _distance * zoom)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("8ecfe3"))
	for cloud: Array in [[40, 0.18, 0.12], [190, 0.34, 0.18], [300, 0.08, 0.12]]:
		var span := size.x / zoom + 80.0
		var left := (fposmod(cloud[0] - _distance * cloud[2], span) - 60.0) * zoom
		var top: float = ground_y * cloud[1] + 60.0
		draw_rect(Rect2(left + 8 * zoom, top, 32 * zoom, 6 * zoom), Color("c9ebf3"))
		draw_rect(Rect2(left, top + 6 * zoom, 48 * zoom, 6 * zoom), Color("c9ebf3"))
	draw_rect(Rect2(0, ground_y - 2 * zoom, size.x, size.y), Color("6cb35c"))
	draw_rect(Rect2(0, ground_y - 2 * zoom, size.x, 4 * zoom), Color("93cf74"))
	var x := -fposmod(_distance, 20.0)
	while x * zoom < size.x:
		draw_rect(Rect2((x + 5) * zoom, ground_y + 14 * zoom, 6 * zoom, 2 * zoom), Color("5a9f4c"))
		draw_rect(Rect2((x + 14) * zoom, ground_y + 28 * zoom, 4 * zoom, 2 * zoom), Color("5a9f4c"))
		x += 20.0

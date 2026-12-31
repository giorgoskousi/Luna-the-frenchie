extends Control
## One card of Luna Memory. It fills its cell and draws itself with a card's proportions.

signal tapped

const SHAPE := 0.8  # width to height
const FLIP_SECONDS := 0.24

var picture: Texture2D
var back: Texture2D
var helmet := false  # the runner's Luna in space
var face_up := false
var matched := false
var _turn := 0.0  # 0 shows the back, 1 the face
var _tween: Tween


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(48, 56)


func flip(up: bool) -> void:
	face_up = up
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_turn, _turn, 1.0 if up else 0.0, FLIP_SECONDS)


func mark_matched() -> void:
	matched = true
	queue_redraw()


func _set_turn(value: float) -> void:
	_turn = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Android touches arrive as mouse clicks too.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()


func _draw() -> void:
	var colors := UI.palette()
	var space := LocalStore.theme == "space"
	var height := minf(size.y, size.x / SHAPE)
	var card := Vector2(height * SHAPE, height)
	# Narrowing to an edge and widening again looks like turning over.
	var width := maxf(absf(cos(_turn * PI)), 0.02)
	var up := _turn > 0.5
	draw_set_transform(size / 2.0, 0.0, Vector2(width, 1.0))
	var box := StyleBoxFlat.new()
	box.bg_color = (Color("e4e2ff") if space else colors.panel) if up else colors.accent
	if up and helmet:
		box.bg_color = Color("2a2a5e")  # her helmet shows against the night sky
	box.border_color = Color("3fbf6a") if matched else colors.border
	box.set_border_width_all(5 if matched else 3)
	box.set_corner_radius_all(14 if space else 8)
	draw_style_box(box, Rect2(-card / 2.0, card))
	var art := picture if up else back
	if art:
		var room := card * (0.8 if up else 0.5)
		# The helmet sticks out of the picture, placed as in the runner (luna_runner.gd).
		var whole := Rect2(Vector2.ZERO, art.get_size())
		if up and helmet:
			whole = whole.merge(Rect2(9, -4, 22, 22))
		var zoom := minf(room.x / whole.size.x, room.y / whole.size.y)
		var corner := -whole.get_center() * zoom
		draw_texture_rect(art, Rect2(corner, art.get_size() * zoom), false,
				Color.WHITE if up else Color(1, 1, 1, 0.85))
		if up and helmet:
			var head := corner + Vector2(20, 7) * zoom
			draw_circle(head, 11.0 * zoom, Color(0.4, 0.85, 1.0, 0.18))
			draw_arc(head, 11.0 * zoom, 0.0, TAU, 32, Color("7dd3fc"), zoom)

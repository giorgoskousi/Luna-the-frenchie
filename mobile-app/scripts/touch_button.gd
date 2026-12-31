extends Control
## A big button that follows its own finger, so that two can be held at once.

signal down
signal up

@export var symbol := ""

var held := false
var _finger := -1


func _ready() -> void:
	add_to_group("touch_buttons")


func _input(event: InputEvent) -> void:
	var finger := -1
	if event is InputEventScreenTouch:
		finger = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:  # a real mouse, on a computer
		finger = 100
	else:
		return
	if not event.pressed:
		if finger == _finger:
			release()
	elif _finger == -1 and is_visible_in_tree() and get_global_rect().has_point(event.position):
		_finger = finger
		held = true
		queue_redraw()
		down.emit()


func release() -> void:
	_finger = -1
	if held:
		held = false
		queue_redraw()
		up.emit()


func _draw() -> void:
	var colors := UI.palette()
	var box := StyleBoxFlat.new()
	box.bg_color = colors.accent if held else colors.button
	box.border_color = colors.border
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var width := font.get_string_size(symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	draw_string(font, Vector2((size.x - width) / 2.0, size.y / 2.0 + 13), symbol,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.WHITE if held else colors.ink)

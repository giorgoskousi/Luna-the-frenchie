extends "res://scripts/arcade_game.gd"
## A game on the website's 320 x 200 canvas, with touch pads beside it (landscape) or below (portrait).

const WORLD := Vector2(320, 200)

@onready var _body: BoxContainer = %Body
@onready var _board: Control = %Board
@onready var _bottom: HBoxContainer = %Bottom
@onready var _left_pad: Control = %LeftPad
@onready var _right_pad: Control = %RightPad

var _zoom := 1.0
var _origin := Vector2.ZERO  # where the world's (0, 0) is inside the board


func _ready() -> void:
	_board.draw.connect(_on_board_draw)
	_board.resized.connect(_fit_board)
	super()


## The size of the world, for a game that needs another canvas.
func world_size() -> Vector2:
	return WORLD

func draw_world() -> void:  # in world units
	pass

func draw_texts() -> void:  # in screen units, so that letters stay sharp
	pass


func layout_game() -> void:
	var wide := size.x > size.y
	_body.vertical = not wide
	_bottom.visible = not wide
	var parent: Control = _body if wide else _bottom
	for pad: Control in [_left_pad, _right_pad]:
		if pad.get_parent() != parent:
			pad.reparent(parent, false)
		pad.size_flags_vertical = Control.SIZE_SHRINK_END
	if wide:
		_body.move_child(_left_pad, 0)
		_body.move_child(_right_pad, -1)
	else:
		_bottom.move_child(_left_pad, 0)
	get_tree().call_group("touch_buttons", "release")


func _fit_board() -> void:
	var world := world_size()
	_zoom = minf(_board.size.x / world.x, _board.size.y / world.y)
	_origin = (_board.size - world * _zoom) / 2.0
	_board.queue_redraw()


func _on_board_draw() -> void:
	_board.draw_set_transform(_origin, 0.0, Vector2(_zoom, _zoom))
	draw_world()
	_board.draw_set_transform(Vector2.ZERO)
	draw_texts()


func _physics_process(delta: float) -> void:
	super(delta)
	_board.queue_redraw()


func rect(color: Color, x: float, y: float, width: float, height: float) -> void:
	_board.draw_rect(Rect2(x, y, width, height), color)


## Outlined text centred on a point of the world.
func world_text(text: String, at: Vector2, color: Color) -> void:
	var font := get_theme_default_font()
	var font_size := int(10 * _zoom)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var spot := _origin + at * _zoom - Vector2(width / 2.0, 0)
	_board.draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color("15100f"))
	_board.draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

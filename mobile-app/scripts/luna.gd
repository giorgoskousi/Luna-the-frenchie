extends BoxContainer
## Luna and her speech bubble: she breathes, talks letter by letter and hops when tapped.

signal petted

const TEXTURES := {
	"retro": [preload("res://assets/dog-closed.png"), preload("res://assets/dog-open.png")],
	"space": [preload("res://assets/space-dog-close.png"), preload("res://assets/space-dog-open.png")],
}
# The small sitting Luna of the calendar.
const SITTING := {
	"retro": [preload("res://assets/luna-sit-closed.png"), preload("res://assets/luna-sit-open.png")],
	"space": [preload("res://assets/luna-sit-space-closed.png"), preload("res://assets/luna-sit-space-open.png")],
}
# Heights inside the square picture, from its top (0) to its bottom (1): the lowest paws, the
# horizon that leaves every paw on the ground, and the middle of the shadow. She lies down when small,
# with a hind paw much higher than the front ones.
const STANDING := {"retro": 0.928, "space": 0.939}
const STANDING_HORIZON := 0.863
const LYING_HORIZON := 0.75
const LYING_SHADOW := 0.85
const LETTER_SECONDS := 0.04
const MOUTH_SECONDS := 0.15

## Small, sitting, with the bubble beside her.
@export var sitting := false
## Draws her this much lower than the ground line was worked out for.
@export var drop := 0.0
## The bubble is at least tall enough for this many whole lines (0: its usual height).
@export var speech_lines := 0
## The bubble grows to fit its text instead of scrolling.
@export var grows := false

@onready var _picture: TextureRect = %Picture
@onready var _area: Control = %Area
@onready var _bubble: PanelContainer = %Bubble
@onready var _speech: RichTextLabel = %Speech

var _line: Callable  # returns the current line in the current language
var _typing := false
var _typed_time := 0.0
var _breath_time := 0.0
var _hop := 0.0
var _hop_tween: Tween


func _ready() -> void:
	_picture.gui_input.connect(_on_picture_input)
	_bubble.gui_input.connect(_on_bubble_input)
	if sitting:
		vertical = false
		size_flags_vertical = Control.SIZE_FILL
		_area.custom_minimum_size = Vector2(130, 140)
		_area.size_flags_vertical = Control.SIZE_FILL
		_bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_speech.custom_minimum_size = Vector2(0, 120)
	if grows:
		_speech.fit_content = true
		_speech.scroll_active = false
	if speech_lines > 0:
		_fit_lines.call_deferred()  # after the screen has set its theme
	_set_mouth(false)


func say(line: Callable) -> void:
	AudioManager.play("bark", false)
	_line = line
	_speech.text = line.call()
	_speech.visible_characters = 0
	_speech.scroll_to_line(0)
	_typed_time = 0.0
	_typing = true


func _fit_lines() -> void:
	var font := _speech.get_theme_font("normal_font")
	var line := font.get_height(_speech.get_theme_font_size("normal_font_size")) \
			+ _speech.get_theme_constant("line_separation")
	# A little over, for emoji, which stand taller than letters.
	_speech.custom_minimum_size.y = ceilf(line * speech_lines + line * 0.25)


## Puts the bubble somewhere else, or back (parent: this node, index 1). She keeps speaking into it.
func place_bubble(parent: Node, index: int) -> void:
	if _bubble.get_parent() != parent:
		_bubble.reparent(parent, false)
		parent.move_child(_bubble, index)


## The square the picture fills, centred in its area, on screen.
func _square() -> Rect2:
	var area := _area.get_global_rect()
	var side := minf(area.size.x, area.size.y)
	return Rect2(area.position + (area.size - Vector2(side, side)) / 2.0, Vector2(side, side))


## Where the horizon should be on screen for her to sit on the ground.
func ground_y() -> float:
	var square := _square()
	return square.position.y + square.size.y * (LYING_HORIZON if sitting else STANDING_HORIZON)


## The shadow under her: the middle of its ellipse, and its half width.
func shadow() -> Vector3:
	var square := _square()
	var height: float = LYING_SHADOW if sitting else STANDING[LocalStore.theme] - 0.02
	return Vector3(square.position.x + square.size.x * 0.48, square.position.y + square.size.y * height + drop,
			square.size.x * (0.38 if sitting else 0.3))


## Redraws after a language or theme change.
func refresh() -> void:
	if _line.is_valid():
		_speech.text = _line.call()
	_finish()


func _process(delta: float) -> void:
	# Breathing, around the feet. The hop is added on top.
	_breath_time += delta
	var breath := sin(_breath_time * 2.2)
	var side := minf(_picture.size.x, _picture.size.y)  # the paws must not move
	_picture.pivot_offset = Vector2(_picture.size.x / 2.0, (_picture.size.y - side) / 2.0 + side * (LYING_SHADOW if sitting else STANDING[LocalStore.theme]))
	_picture.scale = Vector2(1.0 + 0.006 * breath, 1.0 + 0.016 * breath)
	_picture.position = Vector2(0.0, drop - _hop)

	if _typing:
		_typed_time += delta
		_speech.visible_characters = int(_typed_time / LETTER_SECONDS)
		_set_mouth(int(_typed_time / MOUTH_SECONDS) % 2 == 0)
		if _speech.visible_characters >= _speech.get_total_character_count():
			_finish()


func _finish() -> void:
	_typing = false
	_speech.visible_characters = -1
	_set_mouth(false)


func _set_mouth(open: bool) -> void:
	var set_of: Dictionary = SITTING if sitting else TEXTURES
	_picture.texture = set_of[LocalStore.theme][1 if open else 0]


func _is_tap(event: InputEvent) -> bool:
	# Android touches arrive as mouse clicks too.
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


func _on_picture_input(event: InputEvent) -> void:
	if not _is_tap(event):
		return
	# The picture is square and centred; taps beside it do not count.
	var side := minf(_picture.size.x, _picture.size.y)
	if Rect2((_picture.size - Vector2(side, side)) / 2.0, Vector2(side, side)).has_point(event.position):
		AudioManager.play("bark", false)
		_jump()
		petted.emit()


func _jump() -> void:
	if _hop_tween:
		_hop_tween.kill()
	_hop = 0.0
	_hop_tween = create_tween()
	for height: float in [40.0, 22.0]:
		_hop_tween.tween_property(self, "_hop", height, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_hop_tween.tween_property(self, "_hop", 0.0, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _on_bubble_input(event: InputEvent) -> void:
	if _is_tap(event) and _typing:
		_finish()

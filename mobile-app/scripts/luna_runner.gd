extends CharacterBody2D
## Luna in the runner. Her origin is at the left of her picture, level with her feet.

const PixelArt := preload("res://scripts/pixel_art.gd")
const GRAVITY := 950.0
const JUMP_SPEED := 310.0
const SHORT_JUMP_SPEED := 130.0  # letting go early cuts the jump down to this
const JUMP_MEMORY := 0.12  # a press just before landing still counts

var helmet := false
var _textures := [PixelArt.texture("luna_stride"), PixelArt.texture("luna_gather")]
var _frame := 0
var _pressed_for := INF  # seconds since the last unused press


func reset(start: Vector2) -> void:
	position = start
	velocity = Vector2.ZERO
	_pressed_for = INF
	set_stride(0.0)


func press() -> void:
	_pressed_for = 0.0


func release() -> void:
	velocity.y = maxf(velocity.y, -SHORT_JUMP_SPEED)


## One physics step, called by the game while it is running.
func step(delta: float) -> void:
	_pressed_for += delta
	if is_on_floor() and _pressed_for < JUMP_MEMORY:
		velocity.y = -JUMP_SPEED
		AudioManager.play("jump")
		_pressed_for = INF
	velocity.y += GRAVITY * delta
	move_and_slide()


func set_stride(distance: float) -> void:
	_frame = 0 if not is_on_floor() or int(distance / 14.0) % 2 == 0 else 1
	queue_redraw()


func _draw() -> void:
	var picture: Texture2D = _textures[_frame]
	draw_texture(picture, Vector2(0.0, -picture.get_height()))
	if helmet:  # Space mode
		draw_circle(Vector2(20, -13), 11.0, Color(0.4, 0.85, 1.0, 0.18))
		draw_arc(Vector2(20, -13), 11.0, 0.0, TAU, 32, Color("7dd3fc"), 1.0)

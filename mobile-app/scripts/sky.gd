extends Control
## The background of every screen: a retro day with drifting clouds and grass, or, in Space mode,
## stars over the ground of the Moon.

const PX := 6.0  # the size of one "pixel" of the art
const CLOUD := ["....####......", "..########.##.", ".#############", "##############", ".############."]
# [x as a part of the width, y as a part of the sky, size, speed in units a second]
const CLOUDS := [[0.05, 0.08, 1.0, 9.0], [0.55, 0.20, 1.5, 6.0], [0.30, 0.45, 0.8, 12.0], [0.80, 0.60, 1.0, 8.0]]

## Luna's component, when the grass should be where she sits.
var luna: Control

var _time := 0.0
var _redraw_in := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	LocalStore.theme_changed.connect(_on_theme_changed)


func _on_theme_changed(_theme: String) -> void:
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_redraw_in -= delta
	if _redraw_in <= 0.0:  # also follows Luna when the layout changes
		_redraw_in = 0.1  # clouds move in small steps, as they did in old games
		queue_redraw()


func ground_y() -> float:
	if luna:
		return clampf(luna.ground_y() - global_position.y, size.y * 0.3, size.y - 4.0 * PX)
	return size.y * 0.86


func _draw() -> void:
	if LocalStore.theme == "space":
		draw_rect(Rect2(Vector2.ZERO, size), UI.palette().bg)
		UI.draw_stars(self)
		moon(self, ground_y() if luna else snappedf(ground_y(), PX), size)
		_draw_shadow(Color(0.05, 0.05, 0.12, 0.35))
		return
	# Exactly under Luna when she is there; otherwise on the art's pixel grid.
	var ground := ground_y() if luna else snappedf(ground_y(), PX)
	# The sky gets paler towards the horizon, in bands.
	for band in 5:
		draw_rect(Rect2(0, ground * band / 5.0, size.x, ground / 5.0 + 1.0),
				Color("8fd0ee").lerp(Color("d9f2fb"), band / 4.0))
	for cloud: Array in CLOUDS:
		var block: float = PX * cloud[2]
		var width: float = CLOUD[0].length() * block
		var x := fposmod(cloud[0] * size.x + _time * cloud[3], size.x + width) - width
		var y: float = cloud[1] * ground
		for line in CLOUD.size():
			var first: int = CLOUD[line].find("#")
			var count: int = CLOUD[line].count("#")
			draw_rect(Rect2(snappedf(x, PX) + first * block, y + line * block, count * block, block),
					Color("ffffff") if line < CLOUD.size() - 1 else Color("e3f4fb"))
	# Low hills on the horizon.
	var column := 0.0
	while column < size.x:
		var height := snappedf(26.0 + 18.0 * sin(column / 70.0) + 8.0 * sin(column / 29.0), PX)
		draw_rect(Rect2(column, ground - height, PX, height), Color("a9dc8f"))
		column += PX
	draw_rect(Rect2(0, ground, size.x, size.y - ground), Color("7cc466"))
	draw_rect(Rect2(0, ground, size.x, PX), Color("a5dd7f"))
	# Tufts and flowers, in the same places every time.
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in int(size.x * (size.y - ground) / 5000.0):
		var spot := Vector2(random.randf() * size.x, ground + 2.0 * PX + random.randf() * (size.y - ground)).snapped(Vector2(PX, PX))
		if i % 6 == 0:
			draw_rect(Rect2(spot, Vector2(PX, PX)), Color("fff3a3") if i % 12 == 0 else Color("ffc2d4"))
		else:
			draw_rect(Rect2(spot, Vector2(PX * 2.0, PX * 0.5)), Color("5fa84e"))
	_draw_shadow(Color(0.1, 0.25, 0.1, 0.3))


## A soft shadow, so that she clearly touches the ground.
func _draw_shadow(color: Color) -> void:
	if not luna:
		return
	var shade: Vector3 = luna.call("shadow")
	draw_set_transform(Vector2(shade.x, shade.y) - global_position, 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, shade.z, color)
	draw_set_transform(Vector2.ZERO)


## Silver ground with small craters, from `top` down. `scroll` moves it sideways, in screen units.
static func moon(canvas: CanvasItem, top: float, area: Vector2, scroll: float = 0.0) -> void:
	# Low grey ridges on the horizon.
	var column := 0.0
	while column < area.x:
		var far := column + scroll * 0.3
		var height := snappedf(12.0 + 9.0 * sin(far / 80.0) + 5.0 * sin(far / 31.0), PX)
		canvas.draw_rect(Rect2(column, top - height, PX, height), Color("5d6178"))
		column += PX
	canvas.draw_rect(Rect2(0, top, area.x, area.y - top), Color("a3a9bd"))
	canvas.draw_rect(Rect2(0, top, area.x, PX), Color("d8dce8"))
	# Craters in the same places every time: a dark hollow with a lit lower rim.
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var depth := maxf(area.y - top - 3.0 * PX, PX)
	for i in int(area.x * (area.y - top) / 7000.0) + 3:
		var radius := random.randf_range(5.0, 14.0)
		var x := fposmod(random.randf() * area.x - scroll, area.x + 40.0) - 20.0
		var y := top + 2.0 * PX + random.randf() * depth
		canvas.draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.4))
		canvas.draw_circle(Vector2.ZERO, radius, Color("d0d4e2"))
		canvas.draw_circle(Vector2(0, -2.5), radius * 0.85, Color("858ba2"))
		canvas.draw_set_transform(Vector2.ZERO)

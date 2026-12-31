extends Node
## Autoload "UI": the look shared by every screen: scaling per orientation and the two themes.

const PORTRAIT_SIZE := Vector2i(540, 960)
const LANDSCAPE_SIZE := Vector2i(960, 540)

# The colours of the website (theme.css).
const PALETTES := {
	"retro": {
		"bg": Color("faf7f2"), "panel": Color("ffffff"), "ink": Color("2d3142"),
		"border": Color("2d3142"), "accent": Color("ff7a59"), "button": Color("f3ece1"),
		"radius": 6,
	},
	"space": {
		"bg": Color("070718"), "panel": Color("151537"), "ink": Color("eef0ff"),
		"border": Color("8b5cf6"), "accent": Color("4f46e5"), "button": Color("1e1e46"),
		"radius": 16,
	},
}


const CATEGORY_NAMES := {
	"birthday": ["Γενέθλια", "Birthday"],
	"doctor": ["Γιατρός", "Doctor"],
	"personal": ["Προσωπικό", "Personal"],
	"pet": ["Κατοικίδιο", "Pet"],
}
const MARGIN := 16


## Picks from a [Greek, English] pair.
func pick(pair: Array) -> String:
	return pair[1 if LocalStore.language == "en" else 0]


func reminder_title(item: Dictionary) -> String:
	return pick(["Γενέθλια της Luna 🎂", "Luna's birthday 🎂"]) if item.builtin else item.title


## Margins that keep clear of notches, system bars and, if asked, the on-screen keyboard.
func apply_margins(container: MarginContainer, area: Vector2, keyboard: int = 0) -> void:
	var margins := {"left": MARGIN, "top": MARGIN, "right": MARGIN, "bottom": MARGIN}
	if OS.has_feature("mobile"):
		var window := Vector2(get_window().size)
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var to_units := area / window
		margins.left += maxi(0, int(safe.position.x * to_units.x))
		margins.top += maxi(0, int(safe.position.y * to_units.y))
		margins.right += maxi(0, int((window.x - safe.end.x) * to_units.x))
		margins.bottom += maxi(0, int(maxf(window.y - safe.end.y, keyboard) * to_units.y))
	for side: String in margins:
		container.add_theme_constant_override("margin_" + side, margins[side])


func draw_stars(sky: Control) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 14  # the same sky every time
	for i in 90:
		var point := Vector2(random.randf() * sky.size.x, random.randf() * sky.size.y)
		var color := Color("38bdf8") if i % 7 == 0 else Color.WHITE
		sky.draw_circle(point, random.randf_range(0.8, 2.2), Color(color, random.randf_range(0.35, 0.9)))


func _ready() -> void:
	get_window().size_changed.connect(_fit_orientation)
	_fit_orientation()


## Without this, everything would shrink to about half size on a phone held sideways.
func _fit_orientation() -> void:
	var window := get_window()
	var base := LANDSCAPE_SIZE if window.size.x > window.size.y else PORTRAIT_SIZE
	if window.content_scale_size != base:
		window.content_scale_size = base


func palette() -> Dictionary:
	return PALETTES[LocalStore.theme]


func build_theme() -> Theme:
	var colors := palette()
	var result := Theme.new()
	result.default_font_size = 20

	var normal := _box(colors.button, colors.border, colors.radius)
	var active := _box(colors.accent, colors.border, colors.radius)
	var focus := _box(Color.TRANSPARENT, colors.accent, colors.radius)
	focus.shadow_size = 0
	for type in ["Button", "LineEdit"]:
		result.set_stylebox("normal", type, normal)
		result.set_stylebox("focus", type, focus)
	result.set_stylebox("hover", "Button", normal)
	result.set_stylebox("pressed", "Button", active)
	result.set_stylebox("hover_pressed", "Button", active)
	result.set_stylebox("disabled", "Button", normal)
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		result.set_color(state, "Button", colors.ink)
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		result.set_color(state, "Button", Color.WHITE)
	result.set_stylebox("normal", "TextEdit", normal)
	result.set_stylebox("focus", "TextEdit", focus)
	result.set_color("font_color", "TextEdit", colors.ink)
	result.set_color("font_placeholder_color", "TextEdit", Color(colors.ink, 0.5))
	result.set_color("caret_color", "TextEdit", colors.ink)
	result.set_stylebox("panel", "PopupMenu", _box(colors.panel, colors.border, colors.radius))
	result.set_stylebox("hover", "PopupMenu", active)
	result.set_color("font_color", "PopupMenu", colors.ink)
	result.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	result.set_constant("v_separation", "PopupMenu", 20)  # finger-sized rows
	result.set_color("font_color", "Label", colors.ink)
	result.set_color("font_outline_color", "Label", Color.WHITE if LocalStore.theme == "retro" else colors.bg)
	result.set_constant("outline_size", "Label", 6)
	result.set_color("font_color", "LineEdit", colors.ink)
	result.set_color("font_placeholder_color", "LineEdit", Color(colors.ink, 0.5))
	result.set_color("caret_color", "LineEdit", colors.ink)
	result.set_color("default_color", "RichTextLabel", colors.ink)
	result.set_stylebox("panel", "PanelContainer", _box(colors.panel, colors.border, colors.radius))
	return result


func _box(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(3)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(10)
	box.shadow_color = Color(border, 0.35)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	return box

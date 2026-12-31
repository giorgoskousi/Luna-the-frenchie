extends Control
## The frame the tool screens share: theme, background, back button and margins.
## A screen extends this, overrides title() and calls super() first in _ready().

const MENU := "res://scenes/main_menu.tscn"

@onready var sky: Control = %Sky
@onready var _safe_area: MarginContainer = %SafeArea
@onready var _back: Button = %BackButton
@onready var _title_label: Label = %TitleLabel
@onready var _columns: GridContainer = %Columns
@onready var page: ScrollContainer = %Scroll

var _keyboard := 0


## [Greek, English]
func title() -> Array:
	return ["", ""]


func _ready() -> void:
	theme = UI.build_theme()
	_back.text = UI.pick(["◀ Πίσω", "◀ Back"])
	_back.pressed.connect(go_back)
	_title_label.text = UI.pick(title())
	get_tree().quit_on_go_back = false  # Android's back button returns to the menu
	resized.connect(_layout)
	_layout()
	pass_drags(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _process(_delta: float) -> void:
	var keyboard := DisplayServer.virtual_keyboard_get_height() if OS.has_feature("mobile") else 0
	if keyboard != _keyboard:
		_keyboard = keyboard
		_layout()


func go_back() -> void:
	get_tree().change_scene_to_file(MENU)


## Lets a finger that starts on a button still scroll the page.
func pass_drags(node: Node) -> void:
	if node is BaseButton:
		node.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		pass_drags(child)


func _layout() -> void:
	_columns.columns = 2 if size.x > size.y else 1
	UI.apply_margins(_safe_area, size, _keyboard)

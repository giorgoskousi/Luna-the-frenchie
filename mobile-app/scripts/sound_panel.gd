extends Control
## The sound settings window of the main menu: music and effects, each on/off with its volume.
## LocalStore keeps the choices; AudioManager follows them.

@onready var _title: Label = %TitleLabel
@onready var _music_check: CheckButton = %MusicCheck
@onready var _music_slider: HSlider = %MusicSlider
@onready var _music_value: Label = %MusicValue
@onready var _sfx_check: CheckButton = %SfxCheck
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _sfx_value: Label = %SfxValue
@onready var _close: Button = %CloseButton


func _ready() -> void:
	_music_check.toggled.connect(func(on: bool) -> void:
		LocalStore.music = on
		_refresh())
	_sfx_check.toggled.connect(func(on: bool) -> void:
		LocalStore.sound = on
		_refresh())
	_music_slider.value_changed.connect(func(value: float) -> void:
		LocalStore.music_volume = value / 100.0
		_refresh())
	_sfx_slider.value_changed.connect(func(value: float) -> void:
		LocalStore.sfx_volume = value / 100.0
		_refresh())
	# Letting go of the effects bar lets the new volume be heard.
	_sfx_slider.drag_ended.connect(func(_changed: bool) -> void: AudioManager.play("bark"))
	_close.pressed.connect(close)


func open() -> void:
	_style_sliders()  # the theme may have changed since the last time
	_title.text = UI.pick(["Ρυθμίσεις ήχου", "Sound settings"])
	_music_check.text = UI.pick(["🎵 Μουσική", "🎵 Music"])
	_sfx_check.text = UI.pick(["🔊 Ηχητικά εφέ", "🔊 Sound effects"])
	_close.text = UI.pick(["Κλείσιμο", "Close"])
	_music_check.set_pressed_no_signal(LocalStore.music)
	_sfx_check.set_pressed_no_signal(LocalStore.sound)
	_music_slider.set_value_no_signal(LocalStore.music_volume * 100.0)
	_sfx_slider.set_value_no_signal(LocalStore.sfx_volume * 100.0)
	_refresh()
	get_tree().quit_on_go_back = false  # Android's back button closes the window
	show()


func close() -> void:
	hide()
	get_tree().quit_on_go_back = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close()


## The percentages, and a dimmed bar for what is switched off.
func _refresh() -> void:
	_music_value.text = "%d%%" % roundi(_music_slider.value)
	_sfx_value.text = "%d%%" % roundi(_sfx_slider.value)
	for pair: Array in [[_music_slider, LocalStore.music], [_sfx_slider, LocalStore.sound]]:
		var slider: HSlider = pair[0]
		slider.editable = pair[1]
		slider.modulate.a = 1.0 if pair[1] else 0.45


## A chunky bar with a square block to drag, big enough for a finger.
func _style_sliders() -> void:
	var colors := UI.palette()
	var image := Image.create_empty(24, 36, false, Image.FORMAT_RGBA8)
	image.fill(colors.border)
	image.fill_rect(Rect2i(3, 3, 18, 30), colors.button)
	var block := ImageTexture.create_from_image(image)
	for slider: HSlider in [_music_slider, _sfx_slider]:
		slider.add_theme_stylebox_override("slider", _bar(colors.button, colors.border))
		for part in ["grabber_area", "grabber_area_highlight"]:
			slider.add_theme_stylebox_override(part, _bar(colors.accent, colors.border))
		for part in ["grabber", "grabber_highlight", "grabber_disabled"]:
			slider.add_theme_icon_override(part, block)


func _bar(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(3)
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

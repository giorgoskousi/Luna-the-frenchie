extends "res://scripts/screen.gd"
## The five games and each one's online Top 10.

const PixelArt := preload("res://scripts/pixel_art.gd")
# A game can be played once its scene exists. The Top 10 is on the website's server.
const GAMES := {
	"runner": {"title": ["Τρέξε, Luna!", "Run, Luna!"], "icon": "luna_stride", "scene": "res://scenes/game_run_luna.tscn"},
	"frogger": {"title": ["Luna Frogger", "Luna Frogger"], "icon": "luna_front", "scene": "res://scenes/game_frogger.tscn"},
	"space": {"title": ["Space Luna: Εισβολείς", "Space Luna: Invaders"], "icon": "ship", "scene": "res://scenes/game_space_invaders.tscn"},
	"catch": {"title": ["Luna Catch!", "Luna Catch!"], "icon": "bone", "scene": "res://scenes/game_catch.tscn"},
	"memory": {"title": ["Luna Memory", "Luna Memory"], "icon": "paw", "scene": "res://scenes/game_memory.tscn"},
}

@onready var _cards: GridContainer = %Cards
@onready var _board_title: Label = %BoardTitle
@onready var _status: Label = %StatusLabel
@onready var _rows: GridContainer = %Rows

var _latest := 0  # only the answer about the latest choice is shown


func title() -> Array:
	return ["Παιχνίδια", "Games"]


func _ready() -> void:
	super()
	for game: String in GAMES:
		_cards.add_child(_card(game))
	pass_drags(_cards)
	show_board("runner")


func _card(game: String) -> PanelContainer:
	var info: Dictionary = GAMES[game]
	var card := PanelContainer.new()
	card.name = game
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var picture := TextureRect.new()
	picture.texture = PixelArt.texture(info.icon)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(0, 56)
	box.add_child(picture)

	var name_label := _label(UI.pick(info.title), 18)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(name_label)

	var ready_to_play := ResourceLoader.exists(info.scene)
	var play := Button.new()
	play.name = "Play"
	play.text = UI.pick(["▶ Παίξε", "▶ Play"]) if ready_to_play else UI.pick(["Σύντομα", "Soon"])
	play.disabled = not ready_to_play
	play.custom_minimum_size = Vector2(0, 56)
	play.pressed.connect(func() -> void: get_tree().change_scene_to_file(info.scene))
	box.add_child(play)

	var top := Button.new()
	top.name = "Top"
	top.text = "🏆 Top 10"
	top.custom_minimum_size = Vector2(0, 48)
	top.pressed.connect(show_board.bind(game))
	box.add_child(top)
	return card


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


func show_board(game: String) -> void:
	_latest += 1
	var request := _latest
	_board_title.text = "🏆 Top 10 · " + UI.pick(GAMES[game].title)
	for child in _rows.get_children():
		child.queue_free()
	_status.text = UI.pick(["Φόρτωση...", "Loading..."])
	_status.show()
	var reply := await Api.get_top_scores(game)
	if request != _latest:
		return
	if not reply.ok:
		_status.text = UI.pick(["Ο πίνακας δεν φορτώνει. Έχεις internet;", "Cannot load the board. Are you online?"])
		return
	_status.visible = reply.data.is_empty()
	_status.text = UI.pick(["Κανένα σκορ ακόμα!", "No scores yet!"])
	for i in reply.data.size():
		var entry: Dictionary = reply.data[i]
		var cells := [_label("%d." % (i + 1), 20), _label(str(entry.name), 20), _label(str(int(entry.score)), 20)]
		cells[1].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cells[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cells[1].auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		for cell: Label in cells:
			if Api.is_logged_in() and entry.name == Api.username:
				cell.add_theme_color_override("font_color", UI.palette().accent)
			_rows.add_child(cell)

extends Control
## What the games share: start, pause, game over, records and the online Top 10.
## A game overrides the functions of the first section and calls super() in _ready().

enum State { READY, PLAYING, PAUSED, OVER }

const MENU := "res://scenes/games_menu.tscn"

@onready var _hud: MarginContainer = %Hud
@onready var _back: Button = %BackButton
@onready var _score_label: Label = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _overlay: MarginContainer = %Overlay
@onready var _message: Label = %MessageLabel
@onready var _name: LineEdit = %NameEdit
@onready var _send: Button = %SendButton
@onready var _status: Label = %StatusLabel
@onready var _play: Button = %PlayButton
@onready var _menu: Button = %MenuButton

var state := State.READY
var _run := 0  # so a late answer about an old game is ignored
var _keyboard := 0


# ---------- For each game ----------

func game_id() -> String:  # one of LocalStore.GAMES
	return ""

func intro() -> Array:  # [Greek, English]
	return ["", ""]

func score() -> int:
	return 0

func reset_game() -> void:
	pass

## Anything to say above the score when the game ends.
func result_text() -> String:
	return ""

## One physics step while playing. Returns false when the game is over.
func step(_delta: float) -> bool:
	return true

func layout_game() -> void:
	pass

## The sound of the game ending ("" for none).
func end_sound() -> String:
	return "gameover"

## Anything to show next to the score, such as the level.
func hud_extra() -> String:
	return ""


# ---------- Flow ----------

func _ready() -> void:
	theme = UI.build_theme()
	Engine.max_fps = 60
	get_tree().quit_on_go_back = false

	_play.pressed.connect(_on_play)
	_menu.pressed.connect(_leave)
	_back.pressed.connect(_leave)
	_send.pressed.connect(_submit)
	_name.text_submitted.connect(func(_text: String) -> void: _submit())
	resized.connect(_layout)

	_menu.text = UI.pick(["Άλλα παιχνίδια", "Other games"])
	_name.placeholder_text = UI.pick(["Όνομα (3-12 χαρακτήρες)", "Name (3-12 characters)"])
	_layout()
	_reset()
	_show_panel(intro(), ["▶ Ξεκίνα", "▶ Start"])


func _exit_tree() -> void:
	Engine.max_fps = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pause()


func _leave() -> void:
	get_tree().change_scene_to_file(MENU)


func _on_play() -> void:
	if state != State.PAUSED:
		_reset()
	state = State.PLAYING
	_overlay.hide()


func _pause() -> void:
	if state == State.PLAYING:
		state = State.PAUSED
		get_tree().call_group("touch_buttons", "release")
		_show_panel(["Παύση", "Paused"], ["▶ Συνέχεια", "▶ Continue"])


func _reset() -> void:
	_run += 1
	reset_game()
	_update_hud()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	if Alarms.is_ringing():
		_pause()
		return
	var alive := step(delta)
	_update_hud()
	if not alive:
		finish_game()


func _show_panel(message: Array, button: Array, game_over := false) -> void:
	_message.text = UI.pick(message)
	_play.text = UI.pick(button)
	_name.visible = game_over and score() > 0 and not Api.is_logged_in()
	_send.visible = game_over and score() > 0
	_send.disabled = false
	_status.hide()
	_overlay.show()


func finish_game() -> void:
	state = State.OVER
	AudioManager.play(end_sound())
	get_tree().call_group("touch_buttons", "release")
	var points := score()
	var place := LocalStore.add_record(game_id(), points, Api.username)
	var lines := UI.pick(["Σκορ: %d\nΤοπικό ρεκόρ: %d", "Score: %d\nLocal best: %d"]) % [points, LocalStore.best_score(game_id())]
	lines = result_text() + lines
	if place == 1:
		lines = UI.pick(["🏆 Νέο ρεκόρ!\n", "🏆 New record!\n"]) + lines
	_show_panel([lines, lines], ["↻ Ξανά", "↻ Again"], true)
	_send.text = UI.pick(["🌍 Στείλε στο Top 10", "🌍 Send to the Top 10"])
	if Api.is_logged_in():
		_send.text += " (%s)" % Api.username
	_update_hud()
	# A late tap on the controls must not restart the game.
	_play.disabled = true
	get_tree().create_timer(0.6).timeout.connect(_enable_play.bind(_run))


func _enable_play(run: int) -> void:
	if run == _run:
		_play.disabled = false


# ---------- Online Top 10 ----------

func _submit() -> void:
	if state != State.OVER or _send.disabled or not _send.visible:
		return
	var player := "" if Api.is_logged_in() else _name.text.strip_edges()
	if not Api.is_logged_in() and (player.length() < 3 or player.length() > 12):
		_set_status(["Γράψε 3 έως 12 χαρακτήρες.", "Use 3 to 12 characters."])
		return
	var run := _run
	_send.disabled = true
	_set_status(["Αποστολή...", "Sending..."])
	var reply := await Api.submit_score(game_id(), score(), player)
	if run != _run:
		return
	if reply.ok:
		_send.hide()
		_name.hide()
		var rank := int(reply.data.rank)
		_set_status(["Μπράβο! Είσαι στη θέση %d." % rank, "Well done! You're number %d." % rank])
		return
	_send.disabled = false
	match reply.code:
		"not_top_10":
			_send.hide()
			_name.hide()
			_set_status(["Το σκορ δεν μπήκε στο Top 10 αυτή τη φορά.", "Not in the Top 10 this time."])
		"name_registered":
			_set_status(["Το όνομα ανήκει σε εγγεγραμμένο χρήστη.", "That name belongs to a registered user."])
		"name_required":  # the session ran out
			_name.show()
			_send.text = UI.pick(["🌍 Στείλε στο Top 10", "🌍 Send to the Top 10"])
			_set_status(["Η σύνδεση έληξε. Γράψε ένα όνομα.", "Your login expired. Enter a name."])
		"invalid":
			_set_status(["Ο server δεν δέχτηκε το όνομα.", "The server rejected the name."])
		_:
			_set_status(["Δεν στάλθηκε. Έλεγξε τη σύνδεση και δοκίμασε ξανά.", "Not sent. Check your connection and retry."])


func _set_status(pair: Array) -> void:
	_status.text = UI.pick(pair)
	_status.show()


# ---------- Screen ----------

func _update_hud() -> void:
	var text := UI.pick(["Σκορ: %d", "Score: %d"]) % score()
	if not hud_extra().is_empty():
		text += " · " + hud_extra()
	_score_label.text = text
	_best_label.text = UI.pick(["Ρεκόρ: %d", "Best: %d"]) % maxi(score(), LocalStore.best_score(game_id()))


func _process(_delta: float) -> void:
	var keyboard := DisplayServer.virtual_keyboard_get_height() if OS.has_feature("mobile") else 0
	if keyboard != _keyboard:
		_keyboard = keyboard
		UI.apply_margins(_overlay, size, _keyboard)


func _layout() -> void:
	UI.apply_margins(_hud, size)
	UI.apply_margins(_overlay, size, _keyboard)
	layout_game()
	queue_redraw()

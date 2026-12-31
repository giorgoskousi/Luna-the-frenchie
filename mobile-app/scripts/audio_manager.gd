extends Node
## Autoload "AudioManager": every sound of the app. Buttons click by themselves, and the
## background music follows the screen that is open.
## The files are made by tools/make_sounds.py.

const SOUNDS := {
	"click": "res://assets/sounds/click.wav",
	"bark": "res://assets/sounds/bark.wav",
	"jump": "res://assets/sounds/jump.wav",
	"pickup": "res://assets/sounds/pickup.wav",
	"shoot": "res://assets/sounds/shoot.wav",
	"match": "res://assets/sounds/match.wav",
	"hit": "res://assets/sounds/hit.wav",
	"gameover": "res://assets/sounds/gameover.wav",
}
const MUSIC := {
	"menu": "res://assets/sounds/bgm_menu.wav",
	"arcade": "res://assets/sounds/bgm_arcade.wav",
	"space": "res://assets/sounds/bgm_space.wav",
}
## The screens with another tune than the menu's. In Space mode every game plays the space one.
const SCREEN_MUSIC := {
	"game_run_luna": "arcade", "game_frogger": "arcade", "game_catch": "arcade",
	"game_space_invaders": "space",
}
const MUSIC_DB := -10.0  # under the sound effects, so that it does not tire
const SILENCE_DB := -50.0
const FADE_SECONDS := 0.5
## Set this meta on a button that has a sound of its own, or none.
const SILENT := "silent"

var _players := {}
var _music := {}  # tune -> its player
var _fades := {}  # tune -> its running tween
var _tune := "menu"  # the one the open screen asks for


func _ready() -> void:
	# One player for each sound: different sounds overlap, the same one does not pile up.
	for sound: String in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS[sound])  # not preload: the first import comes later
		add_child(player)
		_players[sound] = player
	for tune: String in MUSIC:
		var player := AudioStreamPlayer.new()
		player.stream = load(MUSIC[tune])  # loops, as its import settings say
		player.volume_db = SILENCE_DB
		add_child(player)
		_music[tune] = player
	get_tree().node_added.connect(_on_node_added)
	LocalStore.music_changed.connect(func(_on: bool) -> void: _update_music())
	LocalStore.sound_changed.connect(_on_sound_changed)


## `restart` false leaves a sound that is still playing alone.
func play(sound: String, restart: bool = true) -> void:
	var player: AudioStreamPlayer = _players.get(sound)
	if player == null or not LocalStore.sound or (player.playing and not restart):
		return
	player.play()


## The tune of a screen, by the name of its scene file.
func music_for(screen: String) -> String:
	if LocalStore.theme == "space" and screen.begins_with("game_"):
		return "space"
	return SCREEN_MUSIC.get(screen, "menu")


## Fades to the wanted tune; the same one just carries on.
func _update_music() -> void:
	for tune: String in _music:
		var player: AudioStreamPlayer = _music[tune]
		var wanted: bool = LocalStore.music and tune == _tune
		if wanted and not player.playing:
			player.volume_db = SILENCE_DB
			player.play()
		elif not player.playing:
			continue
		if _fades.has(tune):
			_fades[tune].kill()
		var fade := create_tween()
		fade.tween_property(player, "volume_db", MUSIC_DB if wanted else SILENCE_DB, FADE_SECONDS)
		if not wanted:
			fade.tween_callback(player.stop)
		_fades[tune] = fade


func _on_node_added(node: Node) -> void:
	# A screen is a scene placed directly under the root.
	if node.get_parent() == get_tree().root and node.scene_file_path.begins_with("res://scenes/"):
		_tune = music_for(node.scene_file_path.get_file().get_basename())
		_update_music.call_deferred()
	if node is BaseButton:
		node.pressed.connect(_click.bind(node))


func _click(button: BaseButton) -> void:
	if not button.has_meta(SILENT):
		play("click")


func _on_sound_changed(on: bool) -> void:
	if on:
		return
	for player: AudioStreamPlayer in _players.values():
		player.stop()

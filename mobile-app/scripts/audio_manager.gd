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
	"menu": "res://assets/sounds/bgm_menu.ogg",
	"menu_space": "res://assets/sounds/bgm_menu_space.ogg",
	"arcade": "res://assets/sounds/bgm_arcade.ogg",
	"space": "res://assets/sounds/bgm_space.ogg",
	"arcade_space": "res://assets/sounds/bgm_arcade_space.ogg",
}
## The screens with another tune than the menu's.
const SCREEN_MUSIC := {
	"game_run_luna": "arcade", "game_frogger": "arcade", "game_catch": "arcade",
	"game_space_invaders": "space",
}
## In Space mode the menu's tune turns into its synth version, and a game plays the space tune,
## apart from these.
const SPACE_MODE_MUSIC := {
	"game_run_luna": "arcade_space", "game_catch": "arcade_space", "game_frogger": "arcade",
	"game_memory": "menu_space",
}
# The normal levels, with the volume bars at LocalStore.DEFAULT_VOLUME.
const MUSIC_DB := -6.0
const SFX_DB := -9.0  # so that no effect stands out over the music
const SILENCE_DB := -50.0
const BOOST_DB := 5.0  # what a bar at 100% adds to the normal level
const FADE_SECONDS := 0.5
## Set this meta on a button that has a sound of its own, or none.
const SILENT := "silent"

var _players := {}
var _music := {}  # tune -> its player
var _fades := {}  # tune -> its running tween
var _tune := "menu"  # the one the open screen asks for
var _screen := "main_menu"  # the open screen


func _ready() -> void:
	# One player for each sound: different sounds overlap, the same one does not pile up.
	for sound: String in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS[sound])  # not preload: the first import comes later
		add_child(player)
		_players[sound] = player
	_apply_sfx_volume()
	LocalStore.volume_changed.connect(_apply_volumes)
	for tune: String in MUSIC:
		var player := AudioStreamPlayer.new()
		player.stream = _looping(load(MUSIC[tune]))
		player.volume_db = SILENCE_DB
		add_child(player)
		_music[tune] = player
	get_tree().node_added.connect(_on_node_added)
	LocalStore.music_changed.connect(func(_on: bool) -> void: _update_music())
	LocalStore.theme_changed.connect(func(_theme: String) -> void: play_screen_music(_screen))
	# The first screen is already in the tree by now, and node_added will not report it.
	_adopt(get_tree().root)
	LocalStore.sound_changed.connect(_on_sound_changed)


## `restart` false leaves a sound that is still playing alone.
func play(sound: String, restart: bool = true) -> void:
	var player: AudioStreamPlayer = _players.get(sound)
	if player == null or not LocalStore.sound or (player.playing and not restart):
		return
	player.play()


## A volume bar (0 to 1) as decibels around the `normal` level; 0 is silent.
func _db(normal: float, volume: float) -> float:
	var usual := LocalStore.DEFAULT_VOLUME
	if volume <= usual:
		return normal + linear_to_db(maxf(volume / usual, 0.0001))
	return normal + BOOST_DB * (volume - usual) / (1.0 - usual)


func _music_db() -> float:
	return _db(MUSIC_DB, LocalStore.music_volume)


func _apply_sfx_volume() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.volume_db = _db(SFX_DB, LocalStore.sfx_volume)


## Follows the bars at once, also in the middle of a fade.
func _apply_volumes() -> void:
	_apply_sfx_volume()
	var player: AudioStreamPlayer = _music[_tune]
	if LocalStore.music and player.playing:
		if _fades.has(_tune):
			_fades[_tune].kill()
		player.volume_db = _music_db()


## Loops the whole file, whatever its import settings say. The music is Ogg Vorbis: looping it
## as WAV closed the app on Android.
func _looping(stream: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	stream.loop = true
	stream.loop_offset = 0.0
	return stream


func _adopt(node: Node) -> void:
	for child in node.get_children():
		if child != self:
			_on_node_added(child)
			_adopt(child)


## Starts the tune of a screen, named like its scene file.
func play_screen_music(screen: String) -> void:
	_screen = screen
	_tune = music_for(screen)
	_update_music.call_deferred()


## The tune of a screen, by the name of its scene file.
func music_for(screen: String) -> String:
	var tune: String = SCREEN_MUSIC.get(screen, "menu")
	if LocalStore.theme != "space":
		return tune
	if screen.begins_with("game_"):
		return SPACE_MODE_MUSIC.get(screen, "space")
	return "menu_space" if tune == "menu" else tune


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
		fade.tween_property(player, "volume_db", _music_db() if wanted else SILENCE_DB, FADE_SECONDS)
		if not wanted:
			fade.tween_callback(player.stop)
		_fades[tune] = fade


func _on_node_added(node: Node) -> void:
	# A screen is a scene placed directly under the root.
	if node.get_parent() == get_tree().root and node.scene_file_path.begins_with("res://scenes/"):
		play_screen_music(node.scene_file_path.get_file().get_basename())
	if node is BaseButton and not node.pressed.is_connected(_click):
		node.pressed.connect(_click.bind(node))


func _click(button: BaseButton) -> void:
	if not button.has_meta(SILENT):
		play("click")


func _on_sound_changed(on: bool) -> void:
	if on:
		return
	for player: AudioStreamPlayer in _players.values():
		player.stop()

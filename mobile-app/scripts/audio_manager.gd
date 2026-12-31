extends Node
## Autoload "AudioManager": every sound effect of the app. Buttons click by themselves.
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
## Set this meta on a button that has a sound of its own, or none.
const SILENT := "silent"

var _players := {}


func _ready() -> void:
	# One player for each sound: different sounds overlap, the same one does not pile up.
	for sound: String in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS[sound])  # not preload: the first import comes later
		add_child(player)
		_players[sound] = player
	get_tree().node_added.connect(_on_node_added)
	LocalStore.sound_changed.connect(_on_sound_changed)


## `restart` false leaves a sound that is still playing alone.
func play(sound: String, restart: bool = true) -> void:
	var player: AudioStreamPlayer = _players.get(sound)
	if player == null or not LocalStore.sound or (player.playing and not restart):
		return
	player.play()


func _on_node_added(node: Node) -> void:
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

extends CanvasLayer
## Autoload "Alarms": rings when a reminder's time comes while the app is open.
## With the app closed nothing runs; the calendar screen can hand a reminder to Android for that.

const CHECK_SECONDS := 10.0

var _overlay := Control.new()
var _card := PanelContainer.new()
var _text := Label.new()
var _ok := Button.new()
var _sound := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 10
	_build()
	var timer := Timer.new()
	timer.wait_time = CHECK_SECONDS
	timer.autostart = true
	timer.timeout.connect(check)
	add_child(timer)
	check.call_deferred()


func _notification(what: int) -> void:
	# Coming back from the background: ring for what came due meanwhile.
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		check()


func is_ringing() -> bool:
	return _overlay.visible


func check() -> void:
	if _overlay.visible:
		return
	var due := LocalStore.due_reminders()
	if due.is_empty():
		return
	LocalStore.mark_notified(due)
	var lines: Array[String] = [UI.pick(["🔔 Γαβ! Ήρθε η ώρα:", "🔔 Woof! It's time:"])]
	for item in due:
		lines.append("%02d:%02d  %s" % [item.hour, item.minute, UI.reminder_title(item)])
	_text.text = "\n".join(lines)
	_ok.text = UI.pick(["Εντάξει", "OK"])
	_overlay.theme = UI.build_theme()
	_overlay.show()
	_sound.play()
	Input.vibrate_handheld(600)


func _build() -> void:
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.hide()
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	_card.custom_minimum_size = Vector2(380, 0)
	center.add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	_card.add_child(box)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_text)
	_ok.custom_minimum_size = Vector2(0, 56)
	_ok.pressed.connect(_overlay.hide)
	box.add_child(_ok)
	_sound.stream = _beeps()
	add_child(_sound)


## Three short beeps, made here so that no audio file is needed.
func _beeps() -> AudioStreamWAV:
	const RATE := 22050
	var samples := PackedByteArray()
	samples.resize(RATE * 2)  # one second of 16-bit sound
	for i in RATE:
		var on := fmod(float(i) / RATE, 0.3) < 0.18 and i < RATE * 0.8
		samples.encode_s16(i * 2, int(sin(TAU * 880.0 * i / RATE) * 9000.0) if on else 0)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = samples
	return stream

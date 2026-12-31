extends Node
## Autoload "AndroidBridge": keeps the home screen widgets and the reminder notifications
## (addons/luna_android) up to date. Does nothing on other systems.

const BRIDGE := "com.godot.game.app.luna.LunaBridge"


func _ready() -> void:
	if OS.get_name() != "Android":
		return
	LocalStore.reminders_changed.connect(_on_reminders_changed)
	LocalStore.language_changed.connect(func(_language: String) -> void: sync())
	if not LocalStore.data.reminders.is_empty():
		_ask_permission()
	sync()


func _notification(what: int) -> void:
	# Leaving the app is when the home screen, and so a widget, comes into view.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		sync()


func sync() -> void:
	var android := Engine.get_singleton("AndroidRuntime")
	var bridge = JavaClassWrapper.wrap(BRIDGE)
	if android == null or bridge == null:  # built without the plugin
		return
	bridge.sync(android.getActivity())


func _on_reminders_changed() -> void:
	_ask_permission()
	sync()


## Android 13 and later ask the user; earlier versions allow notifications from the start.
func _ask_permission() -> void:
	OS.request_permission("android.permission.POST_NOTIFICATIONS")

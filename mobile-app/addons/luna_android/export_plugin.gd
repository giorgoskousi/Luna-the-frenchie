@tool
extends EditorExportPlugin
## Adds android/ (Kotlin and resources) to the Gradle build and declares it in the manifest.
## The build template in res://android is generated and not in git, so nothing is edited there by hand.

const SOURCES := "res://addons/luna_android/android"
const TARGET := "res://android/build/src/main"
const PACKAGE := "com.godot.game.app.luna"
## Made by tools/make_icons.py.
const ICONS := "res://icons/launcher/"


func _get_name() -> String:
	return "LunaAndroid"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


## The launcher icons, so that the preset (not in git) needs no setting up.
func _get_export_options_overrides(platform: EditorExportPlatform) -> Dictionary:
	if not _supports_platform(platform):
		return {}
	return {
		"launcher_icons/main_192x192": ICONS + "main_192.png",
		"launcher_icons/adaptive_foreground_432x432": ICONS + "adaptive_foreground_432.png",
		"launcher_icons/adaptive_background_432x432": ICONS + "adaptive_background_432.png",
		"launcher_icons/adaptive_monochrome_432x432": ICONS + "adaptive_monochrome_432.png",
	}


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	if not features.has("android"):
		return
	if not get_option("gradle_build/use_gradle_build"):
		push_error("Luna: turn on 'Use Gradle Build' in the Android preset, or the widgets are left out.")
		return
	# Cleared first, so that a file removed here does not linger in the build.
	var package_dir := TARGET.path_join("java").path_join(PACKAGE.replace(".", "/"))
	if DirAccess.dir_exists_absolute(package_dir):
		for file in DirAccess.get_files_at(package_dir):
			DirAccess.remove_absolute(package_dir.path_join(file))
	_copy(SOURCES.path_join("java"), TARGET.path_join("java"))
	_copy(SOURCES.path_join("res"), TARGET.path_join("res"))


func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		var error := DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
		if error != OK:
			push_error("Luna: cannot copy %s: %s" % [file, error_string(error)])
	for folder in DirAccess.get_directories_at(from):
		_copy(from.path_join(folder), to.path_join(folder))


func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	return PackedStringArray(["androidx.work:work-runtime:2.10.1"])


func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
	var permissions := ""
	for permission: String in ["INTERNET", "POST_NOTIFICATIONS", "RECEIVE_BOOT_COMPLETED", "USE_EXACT_ALARM"]:
		permissions += "<uses-permission android:name=\"android.permission.%s\" />\n" % permission
	# Android 12 has no USE_EXACT_ALARM yet.
	permissions += "<uses-permission android:name=\"android.permission.SCHEDULE_EXACT_ALARM\" android:maxSdkVersion=\"32\" />\n"
	return permissions


func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
	var receivers := ""
	for widget: Array in [["LunaClockWidgetProvider", "clock"], ["LunaWeatherWidgetProvider", "weather"]]:
		receivers += """<receiver android:name="%s.%s" android:exported="false" android:label="@string/luna_widget_%s_name">
	<intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>
	<meta-data android:name="android.appwidget.provider" android:resource="@xml/luna_widget_%s_info" />
</receiver>
""" % [PACKAGE, widget[0], widget[1], widget[1]]
	receivers += "<receiver android:name=\"%s.LunaAlarmReceiver\" android:exported=\"false\" />\n" % PACKAGE
	receivers += "<receiver android:name=\"%s.LunaBootReceiver\" android:exported=\"false\">\n<intent-filter>\n" % PACKAGE
	for action: String in ["BOOT_COMPLETED", "MY_PACKAGE_REPLACED", "TIME_SET", "TIMEZONE_CHANGED"]:
		receivers += "<action android:name=\"android.intent.action.%s\" />\n" % action
	return receivers + "</intent-filter>\n</receiver>\n"

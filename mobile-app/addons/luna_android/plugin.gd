@tool
extends EditorPlugin

const ExportPlugin := preload("res://addons/luna_android/export_plugin.gd")

var _export := ExportPlugin.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)

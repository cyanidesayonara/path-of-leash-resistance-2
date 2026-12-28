@tool
extends EditorPlugin
## Hooks the export up. Nothing here runs in the game, or ships with it.

const TightExport := preload("res://addons/tight_data/tight_export.gd")

var _export: EditorExportPlugin = null


func _enter_tree() -> void:
	_export = TightExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null

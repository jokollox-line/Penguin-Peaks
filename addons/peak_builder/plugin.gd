@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_tool_menu_item("Peak Builder",_launch)

func _exit_tree() -> void:
	remove_tool_menu_item("Peak Builder")

func _launch() -> void:
	EditorInterface.play_custom_scene("res://scenes/maps/peak_builder/editor.tscn")

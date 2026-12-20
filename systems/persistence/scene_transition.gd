extends Node

# Scene transition management.
# Centralised, single entry point for changing and reloading scenes.

class_name SceneTransition

signal scene_changed(path: String)

func change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)
	scene_changed.emit(path)

func reload_current_scene() -> void:
	var current := get_tree().current_scene
	if current == null:
		push_warning("SceneTransition: no current scene to reload")
		return
	change_scene(current.scene_file_path)

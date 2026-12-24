extends Node3D

@onready var penguin: PenguinAnimationController = $ShowcasePenguin/AnimationController

func _ready() -> void:
	$ShowcasePenguin.set_physics_process(false)
	$ShowcasePenguin.position = Vector3(0, 0.67, 0)
	penguin.preview_animation("idle")
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(1.7, 1.35, -3.1)
	camera.look_at(Vector3(0, 0.83, 0))
	camera.current = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://scenes/hub/main.tscn")
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var names := {KEY_1:"idle", KEY_2:"waddle", KEY_3:"waddle_backward", KEY_4:"jump_static", KEY_5:"jump_to_belly", KEY_6:"belly_slide", KEY_7:"falling", KEY_8:"recover_waddle", KEY_9:"surf_lean_left", KEY_0:"surf_lean_right"}
	if names.has(event.keycode):
		penguin.preview_animation(names[event.keycode])
		print("Animation: ", names[event.keycode])

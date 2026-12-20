class_name PenguinAnimationController extends Node

## Presentation-only controller; no movement or collision modifications.
@export var visuals_node: Node3D
@export var movement_controller: SurfMovementController
@onready var player: AnimationPlayer = visuals_node.get_node("AnimationPlayer")
var current_animation: String = ""
var preview_mode := false
var was_grounded := false
var dive_jump := false
var one_shot_remaining := 0.0
var was_sliding := false

func _ready() -> void:
	movement_controller.jumped.connect(trigger_jump)
	_play("idle")

func _process(delta: float) -> void:
	if preview_mode:
		return
	var moving := Vector2(movement_controller.velocity.x, movement_controller.velocity.z)
	var speed := moving.length()
	var on_ground := movement_controller.is_on_floor()
	var surfing := on_ground and movement_controller.movement_state == SurfMovementController.MovementState.SURF
	# Shallow downhill ice also gets the belly-slide presentation. No physics change.
	var downhill_slide := on_ground and speed > 3.0 and movement_controller.floor_normal.dot(Vector3.UP) < 0.985 and Vector2(movement_controller.floor_normal.x, movement_controller.floor_normal.z).dot(moving) > 0.1
	var sliding := surfing or downhill_slide

	# Keep forward facing for backwards waddling. Turn only presentation on other movement.
	var backwards := Input.is_action_pressed("move_backward") and not Input.is_action_pressed("move_forward")
	if speed > 0.25 and not backwards:
		var angle := atan2(-moving.x, -moving.y)
		visuals_node.rotation.y = lerp_angle(visuals_node.rotation.y, angle, minf(delta * 12.0, 1.0))
	if one_shot_remaining > 0.0:
		one_shot_remaining = maxf(0.0, one_shot_remaining - delta)

	if on_ground and not was_grounded and one_shot_remaining <= 0.0 and not sliding:
		trigger_land()
	was_grounded = on_ground

	if sliding:
		one_shot_remaining = 0.0
		was_sliding = true
		dive_jump = false
		if surfing and Input.is_action_pressed("move_left"):
			_play("surf_lean_left")
		elif surfing and Input.is_action_pressed("move_right"):
			_play("surf_lean_right")
		else:
			_play("belly_slide")
		return

	if one_shot_remaining > 0.0:
		return
	if not on_ground:
		_play("belly_slide" if dive_jump and movement_controller.velocity.y > -1.0 and not Input.is_action_pressed("flap") else "falling")
		return
	if was_sliding:
		was_sliding = false
		dive_jump = false
		_one_shot("recover_waddle", 0.34)
		return
	dive_jump = false
	if speed < 0.25:
		_play("idle")
	elif backwards:
		_play("waddle_backward", clampf(speed / 4.0, 0.7, 1.8))
	else:
		_play("waddle", clampf(speed / 4.0, 0.8, 1.8))

func _play(name: String, speed: float = 1.0) -> void:
	if not player.has_animation(name):
		push_error("Missing penguin animation: " + name)
		return
	player.speed_scale = speed
	if current_animation != name:
		current_animation = name
		player.play(name, 0.09)

func _one_shot(name: String, duration: float) -> void:
	one_shot_remaining = duration
	current_animation = ""
	_play(name)

func trigger_jump() -> void:
	var speed := Vector2(movement_controller.velocity.x, movement_controller.velocity.z).length()
	dive_jump = speed > 2.0 and not Input.is_action_pressed("move_backward")
	_one_shot("jump_to_belly" if dive_jump else "jump_static", 0.44 if dive_jump else 0.42)

func trigger_land(_perfect: bool = false) -> void:
	_one_shot("recover_waddle" if was_sliding or dive_jump else "land", 0.34 if was_sliding or dive_jump else 0.25)
	was_sliding = false
	dive_jump = false

func trigger_crash() -> void:
	_one_shot("crash", 0.5)

func trigger_celebration() -> void:
	_one_shot("celebration", 0.8)

func trigger_goggles_adjust() -> void:
	_one_shot("goggles_adjust", 0.6)

func preview_animation(name: String) -> void:
	preview_mode = true
	current_animation = ""
	_play(name)

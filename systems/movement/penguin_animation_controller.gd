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
var presentation_pitch: float = 0.0
var presentation_roll: float = 0.0
var snow: GPUParticles3D
var snow_material: ParticleProcessMaterial

func _ready() -> void:
	movement_controller.jumped.connect(trigger_jump)
	_create_snow()
	_play("idle")

func _process(delta: float) -> void:
	if preview_mode:
		return
	var moving := Vector2(movement_controller.velocity.x, movement_controller.velocity.z)
	var speed := moving.length()
	var on_ground := movement_controller.grounded
	var surfing := on_ground and movement_controller.movement_state == SurfMovementController.MovementState.SURF
	var sliding := on_ground and (surfing or movement_controller.belly_sliding)

	# Keep forward facing for backwards waddling. Turn only presentation on other movement.
	var backwards := Input.is_action_pressed("move_backward") and not Input.is_action_pressed("move_forward")
	if speed > 0.25 and not backwards:
		var angle := atan2(-moving.x, -moving.y)
		visuals_node.rotation.y = lerp_angle(visuals_node.rotation.y, angle, minf(delta * 12.0, 1.0))
	_update_presentation(delta, speed, sliding, on_ground)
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

func _create_snow() -> void:
	snow = GPUParticles3D.new()
	snow.name = "SlideSnow"
	snow.amount = 64
	snow.lifetime = 0.45
	snow.local_coords = false
	snow.emitting = false
	snow.position = Vector3(0, -0.35, 0)
	snow_material = ParticleProcessMaterial.new()
	snow_material.direction = Vector3.UP
	snow_material.spread = 65.0
	snow_material.initial_velocity_min = 0.5
	snow_material.initial_velocity_max = 2.0
	snow_material.gravity = Vector3(0, -5, 0)
	snow_material.scale_min = 0.4
	snow_material.scale_max = 1.0
	snow.process_material = snow_material
	var mesh := SphereMesh.new()
	mesh.radius = 0.035
	mesh.height = 0.07
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.96, 1.0)
	mesh.material = material
	snow.draw_pass_1 = mesh
	movement_controller.add_child.call_deferred(snow)

func _update_presentation(delta: float, speed: float, sliding: bool, on_ground: bool) -> void:
	var pitch_target: float = 0.0
	var roll_target: float = 0.0
	if sliding:
		var normal: Vector3 = movement_controller.floor_normal
		var forward: Vector3 = -visuals_node.global_basis.z
		var right: Vector3 = visuals_node.global_basis.x
		pitch_target = clampf(atan2(normal.dot(forward), normal.y), -0.7, 0.7)
		roll_target = clampf(atan2(-normal.dot(right), normal.y), -0.7, 0.7)
		if movement_controller.tucked:
			pitch_target -= 0.08
	elif not on_ground and speed > 1.0:
		pitch_target = clampf(atan2(movement_controller.velocity.y, speed), -0.35, 0.35)
	var blend: float = 1.0 - exp(-10.0 * delta)
	presentation_pitch = lerpf(presentation_pitch, pitch_target, blend)
	presentation_roll = lerpf(presentation_roll, roll_target, blend)
	visuals_node.rotation.x = presentation_pitch
	visuals_node.rotation.z = presentation_roll
	if is_instance_valid(snow):
		snow.emitting = sliding and speed > 2.0 and movement_controller.surface_type != "rock"
		snow.amount_ratio = clampf(speed / 25.0, 0.1, 1.0)
		snow_material.initial_velocity_max = clampf(speed * 0.15, 1.0, 6.0)

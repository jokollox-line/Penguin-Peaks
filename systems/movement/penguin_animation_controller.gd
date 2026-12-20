class_name PenguinAnimationController extends Node

@export var visuals_node: Node3D
@export var movement_controller: SurfMovementController
@export var goggles_node: Node3D
@export var scarf_node: Node3D
@export var flipper_l: Node3D
@export var flipper_r: Node3D
@export var eye_l: Node3D
@export var eye_r: Node3D
@export var eye_l_white: Node3D
@export var eye_r_white: Node3D
@export var head_node: Node3D
@export var body_node: Node3D

# Animation state
var current_animation: String = ""
var blend_weight: float = 0.0
var blink_timer: float = 0.0
var waddle_timer: float = 0.0
var scarf_wave_timer: float = 0.0
var goggle_adjust_timer: float = 0.0
var is_celebrating: bool = false
var celebration_timer: float = 0.0
var crash_timer: float = 0.0
var land_timer: float = 0.0
var jump_timer: float = 0.0

# Base transform storage for blending
var base_body_rotation: Vector3 = Vector3.ZERO
var base_flipper_l_rotation: Vector3 = Vector3.ZERO
var base_flipper_r_rotation: Vector3 = Vector3.ZERO

const ANIM_IDLE: String = "idle"
const ANIM_WADDLE: String = "waddle"
const ANIM_RUN: String = "run"
const ANIM_JUMP: String = "jump"
const ANIM_BELLY_SLIDE: String = "belly_slide"
const ANIM_SURF_LEFT: String = "surf_lean_left"
const ANIM_SURF_RIGHT: String = "surf_lean_right"
const ANIM_AIR_FLAP: String = "airborne_flap"
const ANIM_AIR_STRAFE: String = "air_strafe_lean"
const ANIM_FALLING: String = "falling"
const ANIM_LANDING: String = "landing"
const ANIM_PERFECT_LANDING: String = "perfect_landing"
const ANIM_CRASH: String = "crash_tumble"
const ANIM_CELEBRATION: String = "celebration"
const ANIM_GOGGLES: String = "goggles_adjust"
const ANIM_BLINK: String = "blink"

func _ready() -> void:
	if movement_controller == null:
		movement_controller = get_node_or_null("..") as SurfMovementController
	if visuals_node == null:
		visuals_node = get_node_or_null("Visuals") as Node3D
	if goggles_node == null and visuals_node != null:
		goggles_node = visuals_node.get_node_or_null("BodyRoot/GoggleAttach") as Node3D
	if scarf_node == null and visuals_node != null:
		scarf_node = visuals_node.get_node_or_null("BodyRoot/ScarfAttach") as Node3D
	if flipper_l == null and visuals_node != null:
		flipper_l = visuals_node.get_node_or_null("BodyRoot/FlipperL") as Node3D
	if flipper_r == null and visuals_node != null:
		flipper_r = visuals_node.get_node_or_null("BodyRoot/FlipperR") as Node3D
	if eye_l == null and visuals_node != null:
		eye_l = visuals_node.get_node_or_null("BodyRoot/EyeL") as Node3D
	if eye_r == null and visuals_node != null:
		eye_r = visuals_node.get_node_or_null("BodyRoot/EyeR") as Node3D
	if head_node == null and visuals_node != null:
		head_node = visuals_node.get_node_or_null("BodyRoot/Head") as Node3D
	if body_node == null and visuals_node != null:
		body_node = visuals_node.get_node_or_null("BodyRoot/Body") as Node3D

	_attach_cosmetics()
	_store_base_transforms()
	_play(ANIM_IDLE)

func _store_base_transforms() -> void:
	base_body_rotation = body_node.rotation_degrees if body_node != null else Vector3.ZERO
	base_flipper_l_rotation = flipper_l.rotation_degrees if flipper_l != null else Vector3.ZERO
	base_flipper_r_rotation = flipper_r.rotation_degrees if flipper_r != null else Vector3.ZERO

func _attach_cosmetics() -> void:
	if goggles_node != null:
		var goggle_scene: PackedScene = load("res://assets/characters/cosmetics/goggles.tscn")
		var goggle_instance: Node3D = goggle_scene.instantiate() as Node3D
		goggles_node.add_child(goggle_instance)
		goggle_instance.position = Vector3.ZERO
		goggle_instance.rotation_degrees = Vector3.ZERO

	if scarf_node != null:
		var scarf_scene: PackedScene = load("res://assets/characters/cosmetics/scarf.tscn")
		var scarf_instance: Node3D = scarf_scene.instantiate() as Node3D
		scarf_node.add_child(scarf_instance)
		scarf_instance.position = Vector3.ZERO
		scarf_instance.rotation_degrees = Vector3.ZERO

func _play(anim_name: String) -> void:
	if current_animation == anim_name and not _is_one_shot(anim_name):
		return
	current_animation = anim_name
	blend_weight = 0.0

func _is_one_shot(anim_name: String) -> bool:
	match anim_name:
		ANIM_JUMP: return true
		ANIM_LANDING: return true
		ANIM_PERFECT_LANDING: return true
		ANIM_CRASH: return true
		ANIM_CELEBRATION: return true
		ANIM_GOGGLES: return true
		ANIM_BLINK: return true
		_: return false

func _process(delta: float) -> void:
	if movement_controller == null:
		return

	# Handle one-shot animation timers
	if jump_timer > 0.0:
		jump_timer -= delta
		if jump_timer <= 0.0:
			_resume_state_animation()
		_apply_jump(delta)
		return
	if land_timer > 0.0:
		land_timer -= delta
		if land_timer <= 0.0:
			_resume_state_animation()
		_apply_landing(delta)
		return
	if crash_timer > 0.0:
		crash_timer -= delta
		if crash_timer <= 0.0:
			_resume_state_animation()
		_apply_crash(delta)
		return
	if celebration_timer > 0.0:
		celebration_timer -= delta
		if celebration_timer <= 0.0:
			is_celebrating = false
			_resume_state_animation()
		_apply_celebration(delta)
		return
	if goggle_adjust_timer > 0.0:
		goggle_adjust_timer -= delta
		if goggle_adjust_timer <= 0.0:
			_resume_state_animation()
		_apply_goggles_adjust(delta)
		return

	# Blink
	blink_timer -= delta
	if blink_timer <= 0.0:
		_play(ANIM_BLINK)
		blink_timer = 2.0 + randf() * 3.0
	if current_animation == ANIM_BLINK:
		_apply_blink(delta)

	# Determine target animation from movement state
	var state: SurfMovementController.MovementState = movement_controller.movement_state
	var vel: Vector3 = movement_controller.velocity
	var h_speed: float = Vector3(vel.x, 0.0, vel.z).length()
	var is_on_floor: bool = movement_controller.grounded

	var target: String = ""
	if not is_on_floor:
		if vel.y < -10.0:
			target = ANIM_FALLING
		elif Input.is_action_pressed("flap"):
			target = ANIM_AIR_FLAP
		elif h_speed > 200.0:
			target = ANIM_AIR_STRAFE
		else:
			target = ANIM_AIR_FLAP
	else:
		if state == SurfMovementController.MovementState.SURF:
			var wish: Vector3 = movement_controller._get_wish_direction()
			var turn: float = wish.x
			if turn < -0.3:
				target = ANIM_SURF_LEFT
			elif turn > 0.3:
				target = ANIM_SURF_RIGHT
			else:
				target = ANIM_BELLY_SLIDE
		elif state == SurfMovementController.MovementState.GROUND:
			if h_speed > 50.0:
				target = ANIM_RUN
			else:
				target = ANIM_WADDLE

	if target != "" and target != current_animation:
		_play(target)

	# Apply current animation
	match current_animation:
		ANIM_IDLE: _apply_idle(delta)
		ANIM_WADDLE: _apply_waddle(delta, h_speed)
		ANIM_RUN: _apply_run(delta, h_speed)
		ANIM_BELLY_SLIDE: _apply_belly_slide(delta)
		ANIM_SURF_LEFT: _apply_surf_lean(delta, -1.0)
		ANIM_SURF_RIGHT: _apply_surf_lean(delta, 1.0)
		ANIM_AIR_FLAP: _apply_air_flap(delta)
		ANIM_AIR_STRAFE: _apply_air_strafe(delta)
		ANIM_FALLING: _apply_falling(delta)

	# Scarf wave when moving fast
	if h_speed > 300.0 and scarf_node != null:
		scarf_wave_timer += delta
		var wave: float = sin(scarf_wave_timer * 12.0)
		scarf_node.rotation_degrees = Vector3(wave * 15.0, 0.0, wave * 8.0)

# --- Animation applicators ---

func _apply_idle(delta: float) -> void:
	waddle_timer += delta * 1.5
	var bob: float = sin(waddle_timer * 2.0) * 0.03
	if body_node != null:
		body_node.position = Vector3(0, bob, 0)
	var flap_sway: float = sin(waddle_timer * 3.0) * 3.0
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(base_flipper_l_rotation.x, base_flipper_l_rotation.y, 25.0 + flap_sway)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(base_flipper_r_rotation.x, base_flipper_r_rotation.y, -25.0 - flap_sway)

func _apply_waddle(delta: float, speed: float) -> void:
	waddle_timer += delta * 6.0
	var sway: float = sin(waddle_timer) * 0.04
	var roll: float = sin(waddle_timer) * 3.0
	if body_node != null:
		body_node.position = Vector3(sway, 0, 0)
		body_node.rotation_degrees = Vector3(base_body_rotation.x, base_body_rotation.y, roll)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(base_flipper_l_rotation.x, base_flipper_l_rotation.y, 25.0 + sin(waddle_timer * 2.0) * 5.0)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(base_flipper_r_rotation.x, base_flipper_r_rotation.y, -25.0 - sin(waddle_timer * 2.0) * 5.0)

func _apply_run(delta: float, speed: float) -> void:
	var run_speed: float = 10.0 + speed * 0.02
	waddle_timer += delta * run_speed
	var sway: float = sin(waddle_timer) * 0.05
	var roll: float = sin(waddle_timer) * 4.0
	if body_node != null:
		body_node.position = Vector3(sway, 0, 0)
		body_node.rotation_degrees = Vector3(base_body_rotation.x, base_body_rotation.y, roll)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(base_flipper_l_rotation.x, base_flipper_l_rotation.y, 25.0 + sin(waddle_timer * 2.0) * 10.0)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(base_flipper_r_rotation.x, base_flipper_r_rotation.y, -25.0 - sin(waddle_timer * 2.0) * 10.0)

func _apply_jump(delta: float) -> void:
	# One-shot squash-and-stretch
	var t: float = 1.0 - (jump_timer / 0.4)
	var squash: float = 1.0 + sin(t * PI) * 0.15
	var stretch: float = 1.0 - sin(t * PI) * 0.1
	if body_node != null:
		body_node.scale = Vector3(squash, stretch, squash)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(base_flipper_l_rotation.x, base_flipper_l_rotation.y, 25.0 + sin(t * PI) * 20.0)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(base_flipper_r_rotation.x, base_flipper_r_rotation.y, -25.0 - sin(t * PI) * 20.0)

func _apply_landing(delta: float) -> void:
	var t: float = 1.0 - (land_timer / 0.3)
	var compress: float = 1.0 + sin(t * PI) * 0.12
	var expand: float = 1.0 - sin(t * PI) * 0.08
	if body_node != null:
		body_node.scale = Vector3(compress, expand, compress)

func _apply_belly_slide(delta: float) -> void:
	if body_node != null:
		body_node.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		body_node.position = Vector3(0, -0.28, 0)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(0.0, 0.0, -90.0)

func _apply_surf_lean(delta: float, direction: float) -> void:
	var lean: float = direction * 12.0
	var flipper_lean: float = direction * 20.0
	if body_node != null:
		body_node.rotation_degrees = Vector3(base_body_rotation.x, base_body_rotation.y, lean)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(base_flipper_l_rotation.x, base_flipper_l_rotation.y, 25.0 + flipper_lean)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(base_flipper_r_rotation.x, base_flipper_r_rotation.y, -25.0 + flipper_lean)

func _apply_air_flap(delta: float) -> void:
	waddle_timer += delta * 15.0
	var flap_angle: float = sin(waddle_timer) * 70.0
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(flap_angle, 30.0, 25.0)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(flap_angle, -30.0, -25.0)
	if body_node != null:
		body_node.rotation_degrees = Vector3(base_body_rotation.x + sin(waddle_timer) * 5.0, base_body_rotation.y, base_body_rotation.z)

func _apply_air_strafe(delta: float) -> void:
	waddle_timer += delta * 6.0
	var strafe_lean: float = sin(waddle_timer) * 15.0
	var input_lean: float = 0.0
	if Input.is_action_pressed("move_left"):
		input_lean -= 15.0
	if Input.is_action_pressed("move_right"):
		input_lean += 15.0
	var total_lean: float = strafe_lean + input_lean
	if body_node != null:
		body_node.rotation_degrees = Vector3(base_body_rotation.x, base_body_rotation.y, total_lean)

func _apply_falling(delta: float) -> void:
	waddle_timer += delta * 3.0
	if body_node != null:
		body_node.rotation_degrees = Vector3(-15.0, 0.0, 0.0)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(base_flipper_l_rotation.x, base_flipper_l_rotation.y, -10.0 + sin(waddle_timer) * 5.0)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(base_flipper_r_rotation.x, base_flipper_r_rotation.y, 10.0 - sin(waddle_timer) * 5.0)

func _apply_crash(delta: float) -> void:
	var spin_speed: float = 1800.0
	var spin: float = crash_timer * spin_speed
	if body_node != null:
		body_node.rotation_degrees = Vector3(spin, 0.0, 0.0)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(200.0, 0.0, 0.0)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(-200.0, 0.0, 0.0)

func _apply_celebration(delta: float) -> void:
	var t: float = 1.0 - (celebration_timer / 0.8)
	var bounce: float = sin(t * PI * 2.0) * 0.1
	var raise: float = sin(t * PI * 4.0) * 115.0
	if body_node != null:
		body_node.position = Vector3(0, bounce, 0)
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(base_flipper_l_rotation.x, base_flipper_l_rotation.y, raise)
	if flipper_r != null:
		flipper_r.rotation_degrees = Vector3(base_flipper_r_rotation.x, base_flipper_r_rotation.y, -raise)

func _apply_goggles_adjust(delta: float) -> void:
	var t: float = 1.0 - (goggle_adjust_timer / 0.6)
	var reach: float = sin(t * PI)  # 0 -> 1 -> 0
	if flipper_l != null:
		flipper_l.rotation_degrees = Vector3(0.0, 0.0, 5.0)
		flipper_l.position = Vector3(-0.3 + reach * 0.3, 0.02 + reach * 0.34, reach * 0.2)

func _apply_blink(delta: float) -> void:
	var t: float = 1.0 - (blink_timer / 0.15) if blink_timer > 0 else 0.0
	# blink_timer already decreased; use a local timer
	var blink_progress: float = clamp((0.15 - blink_timer) / 0.15, 0.0, 1.0)
	var eye_scale_y: float = 1.0
	if blink_progress < 0.5:
		eye_scale_y = 1.0 - (blink_progress / 0.5) * 0.95
	else:
		eye_scale_y = 0.05 + ((blink_progress - 0.5) / 0.5) * 0.95
	if eye_l != null:
		eye_l.scale = Vector3(1.0, eye_scale_y, 1.0)
	if eye_r != null:
		eye_r.scale = Vector3(1.0, eye_scale_y, 1.0)
	if eye_l_white != null:
		eye_l_white.scale = Vector3(1.0, eye_scale_y, 1.0)
	if eye_r_white != null:
		eye_r_white.scale = Vector3(1.0, eye_scale_y, 1.0)
	if blink_timer <= -0.15:
		blink_timer = 2.0 + randf() * 3.0

# --- Public triggers ---

func trigger_land(perfect: bool = false) -> void:
	land_timer = 0.3
	if perfect:
		current_animation = ANIM_PERFECT_LANDING
	else:
		current_animation = ANIM_LANDING

func trigger_jump() -> void:
	jump_timer = 0.4
	current_animation = ANIM_JUMP

func trigger_crash() -> void:
	crash_timer = 0.8
	current_animation = ANIM_CRASH

func trigger_celebration() -> void:
	is_celebrating = true
	celebration_timer = 0.8
	current_animation = ANIM_CELEBRATION

func trigger_goggles_adjust() -> void:
	goggle_adjust_timer = 0.6
	current_animation = ANIM_GOGGLES

func _resume_state_animation() -> void:
	var state: SurfMovementController.MovementState = movement_controller.movement_state
	var vel: Vector3 = movement_controller.velocity
	var h_speed: float = Vector3(vel.x, 0.0, vel.z).length()
	var is_on_floor: bool = movement_controller.grounded

	var target: String = ""
	if not is_on_floor:
		target = ANIM_AIR_FLAP if h_speed > 200.0 else ANIM_FALLING
	else:
		if state == SurfMovementController.MovementState.SURF:
			target = ANIM_BELLY_SLIDE
		elif state == SurfMovementController.MovementState.GROUND:
			target = ANIM_RUN if h_speed > 50.0 else ANIM_WADDLE
	if target != "":
		_play(target)

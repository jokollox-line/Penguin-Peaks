class_name GameCamera extends Node3D

enum CameraMode { THIRD_PERSON, FIRST_PERSON, SURF_CAM }

@export var target: Node3D
@export var mode: CameraMode = CameraMode.THIRD_PERSON
@export var distance: float = 7.0
@export var height: float = 1.8
@export var pitch: float = -18.0
@export var yaw: float = 0.0
@export var lag_speed: float = 10.0
@export var mouse_sensitivity: float = 0.003
@export var fov_base: float = 75.0
@export var fov_speed_scale: float = 0.32
@export var max_speed_fov_bonus: float = 16.0
@export var max_bank_degrees: float = 7.0
var current_bank: float = 0.0
@export var speed_fov_enabled: bool = true
@export var reduced_motion: bool = false
@export var min_distance: float = 1.0
@export var collision_margin: float = 0.25

var camera: Camera3D
var current_pitch: float = deg_to_rad(-18.0)
var current_yaw: float = 0.0
var current_distance: float = 7.0
var aim_forward: Vector3 = Vector3(0, 0, -1)
var aim_right: Vector3 = Vector3(1, 0, 0)

func _ready() -> void:
	camera = get_node_or_null("Camera3D")
	if camera == null:
		var cam = Camera3D.new()
		add_child(cam)
		camera = cam
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	current_pitch = deg_to_rad(pitch)
	current_yaw = deg_to_rad(yaw)
	current_distance = distance
	_aim_vectors()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		current_yaw -= event.relative.x * mouse_sensitivity
		current_pitch = clamp(current_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-85.0), deg_to_rad(85.0))
		_aim_vectors()

func _process(delta: float) -> void:
	if target == null:
		return
	var target_pos: Vector3 = target.global_position

	if mode == CameraMode.FIRST_PERSON:
		var eye: Vector3 = target_pos + Vector3.UP * height
		global_position = eye
		_apply_rotation()
		if camera != null:
			camera.fov = fov_base
			camera.rotation.z = 0.0
		return

	var dir: Vector3 = _direction_from_angles(current_yaw, current_pitch)
	var ideal: Vector3 = target_pos + dir * current_distance + Vector3.UP * height
	var adjusted: Vector3 = _cast_collision(target_pos, ideal, dir)

	if reduced_motion:
		global_position = adjusted
	else:
		global_position = global_position.lerp(adjusted, 1.0 - exp(-lag_speed * delta))

	var look_target: Vector3 = target_pos + Vector3.UP * (height * 0.4)
	look_at(look_target, Vector3.UP)
	_aim_vectors()

	if camera != null:
		var fov: float = fov_base
		if speed_fov_enabled and not reduced_motion and target is CharacterBody3D:
			var speed: float = Vector3(target.velocity.x, 0.0, target.velocity.z).length()
			fov += minf(speed * fov_speed_scale, max_speed_fov_bonus)
		camera.fov = lerpf(camera.fov, clampf(fov, 55.0, 110.0), 1.0 - exp(-6.0 * delta))
		var bank: float = 0.0
		if not reduced_motion and target is SurfMovementController:
			if target.movement_state == SurfMovementController.MovementState.SURF:
				bank = clampf(target.surface_normal.dot(aim_right), -1.0, 1.0) * deg_to_rad(max_bank_degrees)
		current_bank = lerpf(current_bank, bank, 1.0 - exp(-7.0 * delta))
		camera.rotation.z = current_bank

func _direction_from_angles(yaw: float, pitch: float) -> Vector3:
	var cp: float = cos(pitch)
	var sp: float = sin(pitch)
	var cy: float = sin(yaw)
	var cx: float = cos(yaw)
	return Vector3(cp * cy, -sp, cp * cx)

func _apply_rotation() -> void:
	var basis: Basis = Basis(Vector3.UP, current_yaw) * Basis(Vector3(1, 0, 0), current_pitch)
	global_basis = basis

func _aim_vectors() -> void:
	var basis: Basis = Basis(Vector3.UP, current_yaw)
	aim_forward = -basis.z
	aim_right = basis.x
	aim_forward.y = 0.0
	aim_right.y = 0.0
	if aim_forward.length() > 0.0:
		aim_forward = aim_forward.normalized()
	if aim_right.length() > 0.0:
		aim_right = aim_right.normalized()

func _cast_collision(target_pos: Vector3, ideal: Vector3, dir: Vector3) -> Vector3:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(target_pos, ideal)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if target is CollisionObject3D:
		query.exclude = [target.get_rid()]
	var result: Dictionary = space_state.intersect_ray(query)
	if result.has("position"):
		var hit_point: Vector3 = result.position
		var to_hit: Vector3 = hit_point - target_pos
		var hit_dist: float = to_hit.length()
		var clamped: float = clamp(hit_dist - collision_margin, min_distance, current_distance)
		return target_pos.lerp(ideal, clamped / maxf(target_pos.distance_to(ideal), 0.01))
	return ideal

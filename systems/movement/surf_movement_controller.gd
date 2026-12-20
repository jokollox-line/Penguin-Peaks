class_name SurfMovementController extends CharacterBody3D

enum MovementState { GROUND, SURF, AIR }

@export var config: SurfPhysicsConfig
@export var aim_node: Node3D
@export var jump_enabled: bool = true
@export var draw_debug: bool = false
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1
@export var wall_ride_boost: float = 8.0

var movement_state: MovementState = MovementState.AIR
var floor_normal: Vector3 = Vector3.UP
var surface_normal: Vector3 = Vector3.UP
var grounded: bool = false
var collision_count: int = 0
var ground_speed: float = 0.0
var air_speed: float = 0.0
var previous_state: MovementState = MovementState.AIR
var was_on_floor_last: bool = false
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var air_speed_limit: float = 22.0
var air_accel_limit_eff: float = 6.0

signal state_changed(new_state: MovementState)
signal jumped()
signal landed()
signal wall_hit(normal: Vector3)

func _ready() -> void:
	if config == null:
		config = load("res://resources/physics/surf_physics_config.tres")
	floor_snap_length = config.ground_snap_distance
	safe_margin = config.collision_safety_margin
	if aim_node == null:
		aim_node = get_node_or_null("CameraPivot")
	reset_air_tuning()

func _get_wish_direction() -> Vector3:
	var forward: Vector3 = Vector3(0, 0, -1)
	var right: Vector3 = Vector3(1, 0, 0)
	if aim_node != null:
		var basis: Basis = aim_node.global_basis
		forward = -basis.z
		right = basis.x
	forward.y = 0.0
	right.y = 0.0
	if forward.length() > 0.0:
		forward = forward.normalized()
	if right.length() > 0.0:
		right = right.normalized()
	var wishdir: Vector3 = Vector3.ZERO
	if Input.is_action_pressed("move_forward"):
		wishdir += forward
	if Input.is_action_pressed("move_backward"):
		wishdir -= forward
	if Input.is_action_pressed("move_right"):
		wishdir += right
	if Input.is_action_pressed("move_left"):
		wishdir -= right
	if wishdir.length() > 0.0:
		wishdir = wishdir.normalized()
	return wishdir

func _is_surf_surface(normal: Vector3) -> bool:
	return normal.dot(Vector3.UP) < config.surf_angle_threshold

func _is_flat_surface(normal: Vector3) -> bool:
	return normal.dot(Vector3.UP) >= config.flat_angle_threshold

func _project_onto_plane(vec: Vector3, normal: Vector3) -> Vector3:
	return vec - normal * vec.dot(normal)

func _apply_friction(coef: float, delta: float) -> void:
	var speed: float = velocity.length()
	if speed < config.stop_speed:
		return
	var drop: float = speed * coef * delta
	var newspeed: float = speed - drop
	if newspeed < 0.0:
		newspeed = 0.0
	velocity *= newspeed / speed

func _apply_ground_acceleration(wishdir: Vector3, delta: float) -> void:
	var move_dir: Vector3 = _project_onto_plane(wishdir, floor_normal)
	if move_dir.length() > 0.001:
		move_dir = move_dir.normalized()
	else:
		move_dir = wishdir
	var currspeed: float = velocity.dot(move_dir)
	var addspeed: float = config.max_ground_speed - currspeed
	if addspeed > 0.0:
		var accelspeed: float = config.ground_acceleration * config.max_ground_speed * delta
		if accelspeed > addspeed:
			accelspeed = addspeed
		velocity += accelspeed * move_dir

func _apply_surf_acceleration(wishdir: Vector3, delta: float) -> void:
	var move_dir: Vector3 = _project_onto_plane(wishdir, surface_normal)
	if move_dir.length() > 0.001:
		move_dir = move_dir.normalized()
	var currspeed: float = velocity.dot(move_dir)
	var addspeed: float = config.max_ground_speed - currspeed
	if addspeed > 0.0:
		var accelspeed: float = config.ground_acceleration * config.max_ground_speed * delta
		if accelspeed > addspeed:
			accelspeed = addspeed
		velocity += accelspeed * move_dir

func _apply_air_acceleration(wishdir: Vector3, delta: float) -> void:
	var currspeed: float = velocity.dot(wishdir)
	var addspeed: float = air_speed_limit - currspeed
	if addspeed <= 0.0:
		return
	var accelspeed: float = config.air_acceleration * air_speed_limit * delta
	if accelspeed > air_accel_limit_eff * delta:
		accelspeed = air_accel_limit_eff * delta
	if accelspeed > addspeed:
		accelspeed = addspeed
	velocity += accelspeed * wishdir

func _apply_surface_gravity(delta: float) -> void:
	var gravity_vec: Vector3 = Vector3.DOWN * config.gravity
	var along: Vector3 = _project_onto_plane(gravity_vec, floor_normal)
	velocity += along * delta

func _keep_on_surface() -> void:
	var into: float = velocity.dot(floor_normal)
	if into < 0.0:
		velocity -= floor_normal * into

func _apply_gravity(delta: float) -> void:
	velocity += Vector3.DOWN * config.gravity * delta

func _physics_process(delta: float) -> void:
	var wishdir: Vector3 = _get_wish_direction()
	var was_on_floor: bool = is_on_floor()
	var prev_normal: Vector3 = get_floor_normal()

	var just_left_floor: bool = was_on_floor_last and not was_on_floor
	var just_landed: bool = not was_on_floor_last and was_on_floor

	previous_state = movement_state

	# Coyote time: brief grace window after leaving a flat surface
	if was_on_floor:
		coyote_timer = 0.0
	elif just_left_floor:
		coyote_timer = coyote_time
	else:
		coyote_timer = max(coyote_timer - delta, 0.0)

	# Jump buffer: remember a jump pressed in air for use on landing
	if Input.is_action_just_pressed("jump") and not was_on_floor:
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = max(jump_buffer_timer - delta, 0.0)

	if was_on_floor:
		floor_normal = prev_normal
		surface_normal = floor_normal
		var on_surf: bool = _is_surf_surface(floor_normal)
		if on_surf:
			_apply_surf_acceleration(wishdir, delta)
			if config.apply_friction_on_surf:
				_apply_friction(config.surf_friction, delta)
			movement_state = MovementState.SURF
		else:
			_apply_ground_acceleration(wishdir, delta)
			_apply_friction(config.ground_friction, delta)
			movement_state = MovementState.GROUND
		_apply_surface_gravity(delta)
		_keep_on_surface()
	else:
		_apply_air_acceleration(wishdir, delta)
		_apply_gravity(delta)
		movement_state = MovementState.AIR

	if jump_enabled and _is_flat_surface(floor_normal) and Input.is_action_just_pressed("jump"):
		if was_on_floor:
			velocity.y = config.jump_velocity
			jumped.emit()
		elif coyote_timer > 0.0:
			velocity.y = config.jump_velocity
			jumped.emit()
			coyote_timer = 0.0
	elif just_landed and jump_buffer_timer > 0.0 and _is_flat_surface(floor_normal):
		velocity.y = config.jump_velocity
		jumped.emit()
		jump_buffer_timer = 0.0
	elif just_landed:
		jump_buffer_timer = 0.0

	move_and_slide()
	collision_count = get_slide_collision_count()

	for i in range(get_slide_collision_count()):
		var collision: KinematicCollision3D = get_slide_collision(i)
		var normal: Vector3 = collision.get_normal()
		if normal.dot(Vector3.UP) < 0.2:
			wall_hit.emit(normal)
			# Wall-ride: small tangential boost along steep walls to conserve surf momentum
			var wall_tangent: Vector3 = _project_onto_plane(velocity, normal)
			if wall_tangent.length() > 0.001:
				wall_tangent = wall_tangent.normalized()
			else:
				wall_tangent = _project_onto_plane(wishdir, normal)
				if wall_tangent.length() > 0.001:
					wall_tangent = wall_tangent.normalized()
				else:
					wall_tangent = Vector3(1, 0, 0)
			velocity += wall_tangent * wall_ride_boost * delta

	grounded = is_on_floor()
	if grounded:
		floor_normal = get_floor_normal()
		surface_normal = floor_normal

	ground_speed = Vector3(velocity.x, 0.0, velocity.z).length()
	air_speed = ground_speed

	was_on_floor_last = was_on_floor

	if movement_state != previous_state:
		state_changed.emit(movement_state)
		if movement_state == MovementState.GROUND and previous_state == MovementState.AIR:
			landed.emit()

func get_velocity_vector() -> Vector3:
	return velocity

func set_velocity_vector(new_velocity: Vector3) -> void:
	velocity = new_velocity

func reset_movement() -> void:
	velocity = Vector3.ZERO
	movement_state = MovementState.AIR
	grounded = false
	collision_count = 0
	ground_speed = 0.0
	air_speed = 0.0
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	was_on_floor_last = false
	reset_air_tuning()

func apply_course_air_tuning(speed_multiplier: float, accel_multiplier: float) -> void:
	air_speed_limit = config.max_air_speed * speed_multiplier
	air_accel_limit_eff = config.air_accel_limit * accel_multiplier

func reset_air_tuning() -> void:
	air_speed_limit = config.max_air_speed
	air_accel_limit_eff = config.air_accel_limit

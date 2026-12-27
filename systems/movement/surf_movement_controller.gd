class_name SurfMovementController extends CharacterBody3D

enum MovementState { GROUND, SURF, AIR }

@export var config: SurfPhysicsConfig
@export var aim_node: Node3D
@export var jump_enabled: bool = true
@export var draw_debug: bool = false
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1
@export var wall_ride_boost: float = 8.0

@export var slide_entry_speed: float = 6.0
@export var slide_exit_speed: float = 4.0
@export var slide_friction: float = 0.08
@export var waddle_speed: float = 4.5
@export var carve_acceleration: float = 12.0
@export var brake_friction: float = 1.8
@export var ramp_snap_distance: float = 0.06
@export var landing_retention: float = 0.98
var belly_sliding: bool = false
var landing_quality: float = 0.0
var surface_type: String = "ice"
var flipper_available: bool = true
var tucked: bool = false

func _surface_drag() -> float:
	match surface_type:
		"powder": return 1.4
		"packed_snow": return 0.35
		"rock": return 2.5
		_: return slide_friction

func _read_surface() -> void:
	for i in range(get_slide_collision_count()):
		var contact: KinematicCollision3D = get_slide_collision(i)
		if contact.get_normal().dot(Vector3.UP) < 0.17:
			continue
		var body: Object = contact.get_collider()
		if body != null:
			surface_type = str(body.get_meta("surf_surface", "ice"))
			return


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
signal landing_evaluated(quality: float)
signal wall_hit(normal: Vector3)
signal impact_detected(severity: int, impact_speed: float)
var impact_cooldown: float = 0.0

func _ready() -> void:
	if config == null:
		config = load("res://resources/physics/surf_physics_config.tres")
	floor_max_angle = deg_to_rad(80.0)
	floor_stop_on_slope = false
	floor_snap_length = config.ground_snap_distance
	safe_margin = config.collision_safety_margin
	if aim_node == null:
		aim_node = get_node_or_null("CameraPivot")
	reset_air_tuning()

func _get_wish_direction() -> Vector3:
	var forward: Vector3 = Vector3(0, 0, -1)
	var right: Vector3 = Vector3(1, 0, 0)
	if aim_node is GameCamera:
		forward = aim_node.aim_forward
		right = aim_node.aim_right
	elif aim_node != null:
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
	return normal.dot(Vector3.UP) > 0.17 and normal.dot(Vector3.UP) < config.surf_angle_threshold

func _is_flat_surface(normal: Vector3) -> bool:
	return normal.dot(Vector3.UP) >= config.flat_angle_threshold

func _project_onto_plane(vec: Vector3, normal: Vector3) -> Vector3:
	return vec - normal * vec.dot(normal)

func _apply_friction(coef: float, delta: float) -> void:
	var speed: float = velocity.length()
	if speed < config.stop_speed:
		velocity = Vector3.ZERO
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
	var addspeed: float = waddle_speed - currspeed
	if addspeed > 0.0:
		var accelspeed: float = config.ground_acceleration * waddle_speed * delta
		if accelspeed > addspeed:
			accelspeed = addspeed
		velocity += accelspeed * move_dir

func _apply_surf_acceleration(wishdir: Vector3, delta: float) -> void:
	var move_dir: Vector3 = _project_onto_plane(wishdir, surface_normal)
	if move_dir.length() > 0.001:
		move_dir = move_dir.normalized()
	var currspeed: float = velocity.dot(move_dir)
	var addspeed: float = waddle_speed - currspeed
	if addspeed > 0.0:
		var accelspeed: float = config.ground_acceleration * waddle_speed * delta
		if accelspeed > addspeed:
			accelspeed = addspeed
		velocity += accelspeed * move_dir

func _apply_air_acceleration(wishdir: Vector3, delta: float) -> void:
	if wishdir.is_zero_approx():
		return
	wishdir = wishdir.normalized()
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

# Carving rotates tangential momentum without manufacturing speed.
func _carve(wishdir: Vector3, normal: Vector3, delta: float) -> void:
	var tangent: Vector3 = _project_onto_plane(velocity, normal)
	var speed: float = tangent.length()
	var desired: Vector3 = _project_onto_plane(wishdir, normal).normalized()
	if speed < 0.1 or desired.is_zero_approx():
		return
	var direction: Vector3 = tangent / speed
	var angle: float = direction.signed_angle_to(desired, normal)
	var turn: float = clampf(angle, -carve_acceleration * delta / speed, carve_acceleration * delta / speed)
	velocity = tangent.rotated(normal, turn)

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
	impact_cooldown = maxf(0.0, impact_cooldown - delta)
	var wishdir: Vector3 = _get_wish_direction()
	var on_floor: bool = is_on_floor()
	var dive_pressed: bool = Input.is_physical_key_pressed(KEY_SHIFT)
	tucked = dive_pressed and (belly_sliding or not on_floor)
	previous_state = movement_state
	if on_floor:
		flipper_available = true
		_read_surface()
		floor_normal = get_floor_normal()
		surface_normal = floor_normal
		coyote_timer = coyote_time if _is_flat_surface(floor_normal) else 0.0
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	var launch: bool = jump_enabled and jump_buffer_timer > 0.0 and coyote_timer > 0.0
	if launch:
		velocity.y = maxf(velocity.y, config.jump_velocity)
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		jumped.emit()
	elif on_floor:
		var surf: bool = _is_surf_surface(floor_normal)
		var speed: float = _project_onto_plane(velocity, floor_normal).length()
		var dive: bool = Input.is_action_pressed("move_forward") and speed >= waddle_speed * 0.95 and floor_normal.dot(Vector3.UP) < 0.985
		belly_sliding = surf or dive or (dive_pressed and speed > 1.0) or speed >= (slide_exit_speed if belly_sliding else slide_entry_speed)
		_keep_on_surface()
		if surf or belly_sliding:
			_carve(wishdir, floor_normal, delta)
			if Input.is_action_pressed("move_backward") and not surf:
				_apply_friction(brake_friction, delta)
			var drag: float = _surface_drag()
			if surf and surface_type == "ice":
				drag = config.surf_friction if config.apply_friction_on_surf else 0.0
			_apply_friction(drag * (0.65 if tucked else 1.0), delta)
		else:
			_apply_friction(config.ground_friction, delta)
			_apply_ground_acceleration(wishdir, delta)
		_apply_surface_gravity(delta)
	else:
		_apply_air_acceleration(wishdir, delta)
		if flipper_available and Input.is_action_just_pressed("flap") and not wishdir.is_zero_approx():
			var horizontal: Vector3 = Vector3(velocity.x, 0, velocity.z)
			if horizontal.length() > 0.1:
				var angle: float = horizontal.normalized().signed_angle_to(wishdir, Vector3.UP)
				horizontal = horizontal.rotated(Vector3.UP, clampf(angle, -0.12, 0.12))
				velocity.x = horizontal.x
				velocity.z = horizontal.z
				flipper_available = false
		_apply_gravity(delta)
	# Short snap on ramps allows natural lip departures instead of magnetic attachment.
	floor_snap_length = ramp_snap_distance if on_floor and _is_surf_surface(floor_normal) else config.ground_snap_distance
	if launch:
		floor_snap_length = 0.0
	var incoming: Vector3 = velocity
	move_and_slide()
	collision_count = get_slide_collision_count()
	var strongest_impact: float = 0.0
	for i in range(collision_count):
		var normal: Vector3 = get_slide_collision(i).get_normal()
		if normal.dot(Vector3.UP) <= 0.17:
			wall_hit.emit(normal)
			strongest_impact = maxf(strongest_impact, maxf(0.0, -incoming.dot(normal)))
		elif not on_floor:
			strongest_impact = maxf(strongest_impact, maxf(0.0, -incoming.dot(normal)))
	if strongest_impact >= 4.0 and impact_cooldown <= 0.0:
		var severity: int = 3 if strongest_impact >= 18.0 else (2 if strongest_impact >= 9.0 else 1)
		impact_cooldown = 0.55
		impact_detected.emit(severity, strongest_impact)
	grounded = is_on_floor() and not launch
	if grounded:
		floor_normal = get_floor_normal()
		surface_normal = floor_normal
		movement_state = MovementState.SURF if _is_surf_surface(floor_normal) else MovementState.GROUND
		# CharacterBody3D's grounded move_and_slide clears vertical velocity.
		# Repeatedly projecting that flattened vector on a steep ramp destroys
		# tangential speed every tick. Carry the pre-move tangent through a
		# clean floor contact; never restore momentum through a wall/corner.
		var clean_floor_contact := true
		for i in range(collision_count):
			var contact_normal := get_slide_collision(i).get_normal()
			# A near-vertical bank and an adjacent wall can have almost parallel
			# normals. Explicitly exclude wall contacts even if their dot product
			# with the floor is high; otherwise we restore velocity into the wall.
			if contact_normal.dot(Vector3.UP) <= 0.17 or contact_normal.dot(floor_normal) < 0.95:
				clean_floor_contact = false
		if on_floor and clean_floor_contact and not launch:
			velocity = _project_onto_plane(incoming, floor_normal)
		if previous_state == MovementState.AIR and not launch:
			var tangent: Vector3 = _project_onto_plane(incoming, floor_normal)
			landing_quality = clampf(tangent.length() / maxf(incoming.length(), 0.001), 0.0, 1.0)
			# Recover only collision-lost tangent, never normal impact energy.
			if clean_floor_contact and collision_count == 1 and tangent.length() > velocity.length() and incoming.dot(floor_normal) < 0.0:
				velocity = tangent * clampf(landing_retention, 0.0, 1.0)
			landing_evaluated.emit(landing_quality)
		if movement_state == MovementState.SURF or Vector2(velocity.x, velocity.z).length() >= slide_entry_speed:
			belly_sliding = true
	else:
		movement_state = MovementState.AIR
	ground_speed = Vector3(velocity.x, 0.0, velocity.z).length()
	air_speed = ground_speed
	was_on_floor_last = grounded
	if movement_state != previous_state:
		state_changed.emit(movement_state)
		if grounded and previous_state == MovementState.AIR:
			landed.emit()

func get_velocity_vector() -> Vector3:
	return velocity

func set_velocity_vector(new_velocity: Vector3) -> void:
	velocity = new_velocity

func reset_movement() -> void:
	impact_cooldown = 0.0
	belly_sliding = false
	landing_quality = 0.0
	surface_type = "ice"
	flipper_available = true
	tucked = false
	floor_normal = Vector3.UP
	surface_normal = Vector3.UP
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

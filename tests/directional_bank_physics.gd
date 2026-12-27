extends SceneTree
## Physical fixtures use the production player, camera and collision. Only the corner
## stress fixture seeds an initial tangent; ordinary bank and air trials use inputs.
var failures := 0
const PENGUIN := preload("res://scenes/player/penguin.tscn")

func _initialize() -> void:
	call_deferred("_run")

func check(label: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func ticks(n: int) -> void:
	for i in range(n):
		await physics_frame

func add_box(world: Node3D, size: Vector3, pos: Vector3, orientation: Basis = Basis.IDENTITY) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 1
	body.set_meta("surf_surface", "ice")
	world.add_child(body)
	body.basis = orientation
	body.position = pos
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)

func spawn(world: Node3D, pos: Vector3, yaw: float = 0.0) -> SurfMovementController:
	var penguin := PENGUIN.instantiate() as SurfMovementController
	world.add_child(penguin)
	penguin.position = pos
	var camera := GameCamera.new()
	camera.yaw = yaw
	camera.target = penguin
	world.add_child(camera)
	penguin.aim_node = camera
	return penguin

func new_world() -> Node3D:
	var world := Node3D.new()
	root.add_child(world)
	return world

func retire(world: Node3D) -> void:
	world.queue_free()
	await process_frame
	await process_frame

func bank_trial(bank: float, action: String, yaw: float = 0.0) -> Dictionary:
	var world := new_world()
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-12.0)) * Basis(Vector3.BACK, deg_to_rad(bank))
	add_box(world, Vector3(180, 1, 180), -basis.y * 0.5, basis)
	var p := spawn(world, Vector3(0, 1.3, 0), yaw)
	await ticks(30)
	var start := p.position
	var v0 := p.velocity
	var surf_frames := 0
	if not action.is_empty():
		Input.action_press(action)
	for i in range(60):
		await physics_frame
		if p.grounded and p.movement_state == SurfMovementController.MovementState.SURF and p.belly_sliding:
			surf_frames += 1
	if not action.is_empty():
		Input.action_release(action)
	var drop := start.y - p.position.y
	var kinetic_gain := p.velocity.length_squared() - v0.length_squared()
	var gravitational_budget := 2.0 * p.config.gravity * drop
	var result := {"delta": p.position - start, "speed": p.velocity.length(), "surf": surf_frames, "energy_error": kinetic_gain - gravitational_budget, "budget": gravitational_budget}
	print("BANK angle=", bank, " action=", action, " yaw=", yaw, " result=", result)
	await retire(world)
	return result

func air_trial(action: String, yaw: float) -> Dictionary:
	var world := new_world()
	add_box(world, Vector3(180, 1, 180), Vector3(0, -0.5, 0))
	var p := spawn(world, Vector3(0, 20, 0), yaw)
	await ticks(2)
	var v0 := p.velocity
	Input.action_press(action)
	await ticks(30)
	Input.action_release(action)
	var result := {"velocity": p.velocity - v0, "air": p.movement_state == SurfMovementController.MovementState.AIR and not p.grounded, "limit": p.air_accel_limit_eff * 0.5}
	print("AIR action=", action, " yaw=", yaw, " result=", result)
	await retire(world)
	return result

func corner_trial(side: float) -> bool:
	var world := new_world()
	var bank := 75.0
	var basis := Basis(Vector3.BACK, deg_to_rad(-side * bank))
	add_box(world, Vector3(120, 1, 120), -basis.y * 0.5, basis)
	add_box(world, Vector3(0.5, 100, 100), Vector3(-side * 1.05, 0, 0))
	var p := spawn(world, Vector3(side * 2.0, -tan(deg_to_rad(bank)) * 2.0 + 1.35, 0))
	await ticks(30)
	var settled := p.grounded and p.movement_state == SurfMovementController.MovementState.SURF
	# Deterministic collision stress setup, not an earned gameplay run: a fast
	# uphill tangent approaches a nearly parallel vertical wall.
	p.velocity = Vector3(-side * 8.0, 8.0 * tan(deg_to_rad(bank)), 0)
	var hit := false
	var safe := true
	var first_normal_speed := 0.0
	var impact_count := [0]
	p.impact_detected.connect(func(_severity: int, _speed: float): impact_count[0] += 1)
	for i in range(65):
		var pre_speed := p.velocity.length()
		await physics_frame
		for j in range(p.get_slide_collision_count()):
			var normal := p.get_slide_collision(j).get_normal()
			if normal.dot(Vector3.UP) > 0.17:
				continue
			var normal_speed := p.velocity.dot(normal)
			if not hit:
				first_normal_speed = normal_speed
				hit = true
			safe = safe and normal_speed >= -0.05 and p.velocity.length() <= pre_speed + p.config.gravity / 60.0 + 0.05
	print("CORNER side=", side, " hit=", hit, " first_wall_normal_speed=", first_normal_speed, " impact_events=", impact_count[0], " safe=", safe)
	await retire(world)
	return settled and hit and safe and impact_count[0] >= 1

func waddle_and_jump_trial() -> bool:
	var world := new_world()
	add_box(world, Vector3(180, 1, 180), Vector3(0, -0.5, 0))
	var p := spawn(world, Vector3(0, 1.3, 0))
	await ticks(50)
	Input.action_press("move_forward")
	await ticks(60)
	Input.action_release("move_forward")
	var waddle := p.grounded and p.movement_state == SurfMovementController.MovementState.GROUND and not p.belly_sliding and p.velocity.length() > 3.5 and p.velocity.length() <= p.waddle_speed + 0.1
	Input.action_press("jump")
	await ticks(2)
	Input.action_release("jump")
	var launched := not p.grounded and p.movement_state == SurfMovementController.MovementState.AIR and p.velocity.y > 0.0
	await ticks(90)
	var landed := p.grounded and p.movement_state == SurfMovementController.MovementState.GROUND
	print("WADDLE waddle=", waddle, " jump=", launched, " landed=", landed)
	await retire(world)
	return waddle and launched and landed

func _run() -> void:
	check("flat waddle remains distinct from surf and jumps and lands normally", await waddle_and_jump_trial())
	var right := await bank_trial(-35.0, "")
	var left := await bank_trial(35.0, "")
	check("mirrored banks sustain surf and accelerate downhill from rest", right.surf == 60 and left.surf == 60 and right.speed > 5.0 and left.speed > 5.0 and right.delta.x > 2.0 and left.delta.x < -2.0)
	check("mirrored banks conserve speed and displacement symmetry", absf(right.speed - left.speed) < 0.05 and absf(right.delta.x + left.delta.x) < 0.05 and absf(right.delta.y - left.delta.y) < 0.05)
	check("gravity-only banks respect gravitational energy budget", right.energy_error <= 0.5 and left.energy_error <= 0.5 and right.budget > 0 and left.budget > 0)
	var uphill_right := await bank_trial(-35.0, "move_left")
	var uphill_left := await bank_trial(35.0, "move_right")
	var downhill_right := await bank_trial(-35.0, "move_right")
	var downhill_left := await bank_trial(35.0, "move_left")
	check("holding uphill A/D counteracts lateral fall on both bank directions", uphill_right.surf == 60 and uphill_left.surf == 60 and absf(uphill_right.delta.x) < absf(right.delta.x) * 0.25 and absf(uphill_left.delta.x) < absf(left.delta.x) * 0.25)
	check("downhill A/D produces mirror-symmetric bank steering", downhill_right.delta.x > 2.0 and downhill_left.delta.x < -2.0 and absf(downhill_right.delta.x + downhill_left.delta.x) < 0.05)
	check("carving does not manufacture energy", uphill_right.energy_error <= 0.5 and uphill_left.energy_error <= 0.5 and downhill_right.energy_error <= 0.5 and downhill_left.energy_error <= 0.5)
	var turned := await bank_trial(35.0, "move_left", 180.0)
	check("180-degree camera turn reverses lateral input in world space", turned.delta.distance_to(uphill_left.delta) < 0.05)
	var a := await air_trial("move_left", 0.0)
	var d := await air_trial("move_right", 0.0)
	var yawed := await air_trial("move_right", 90.0)
	check("air A and D steer opposite directions within acceleration limit", a.air and d.air and a.velocity.x < -2.5 and d.velocity.x > 2.5 and absf(a.velocity.x) <= a.limit + 0.1 and absf(d.velocity.x) <= d.limit + 0.1 and absf(a.velocity.x + d.velocity.x) < 0.05)
	check("air strafe follows camera yaw rather than world axis", yawed.air and yawed.velocity.z < -2.5 and absf(yawed.velocity.x) < 0.05)
	check("positive-bank steep corner never restores into-wall momentum", await corner_trial(1.0))
	check("negative-bank steep corner never restores into-wall momentum", await corner_trial(-1.0))
	check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("DIRECTIONAL BANK PHYSICS failures=", failures)
	quit(failures)

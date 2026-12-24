extends Node3D

var penguin: SurfMovementController
var camera_rig: GameCamera
var debug_label: Label
var frame_time_sum: float = 0.0
var frame_count: int = 0
var fps: float = 0.0
var peak_speed: float = 0.0
var station: int = 0
var stations: Array[Vector3] = [Vector3(0, 9.5, 15), Vector3(100, 2, 20), Vector3(140, 16, 20), Vector3(180, 12, 20), Vector3(220, 22, 20), Vector3(260, 2, 20), Vector3(300, 2, 20)]
var station_names: Array[String] = ["Original course", "Acceleration", "Variable slopes", "Halfpipe", "Transfer gaps", "Material lanes", "High speed"]

func _ready() -> void:
	_build_lab_geometry()
	_build_test_stations()
	_add_lighting()
	penguin = _spawn_penguin()
	camera_rig = _spawn_camera()
	debug_label = _create_debug_overlay()
	var nav := PlaytestNavigation.new()
	nav.name = "PlaytestNavigation"
	add_child(nav)

func _spawn_penguin() -> SurfMovementController:
	var scene: PackedScene = load("res://scenes/player/penguin.tscn")
	var instance: Node = scene.instantiate()
	add_child(instance)
	var controller: SurfMovementController = instance as SurfMovementController
	controller.global_position = Vector3(0, 9.5, 15)
	controller.reset_movement()
	return controller

func _spawn_camera() -> GameCamera:
	var cam: GameCamera = GameCamera.new()
	add_child(cam)
	cam.target = penguin
	cam.mode = GameCamera.CameraMode.THIRD_PERSON
	cam.global_position = penguin.global_position + Vector3(0, 4, 7)
	penguin.aim_node = cam
	return cam

func _create_debug_overlay() -> Label:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var label: Label = Label.new()
	label.anchor_left = 0.0
	label.anchor_top = 0.0
	label.anchor_right = 0.0
	label.anchor_bottom = 0.0
	label.offset_left = 12.0
	label.offset_top = 12.0
	label.add_theme_color_override("font_color", Color(0.1, 1, 0.1))
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(label)
	return label

func _add_static_box(node_name: String, position: Vector3, rotation_deg: Vector3, size: Vector3, color: Color = Color(0.82, 0.92, 0.99)) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position
	body.rotation_degrees = rotation_deg
	body.collision_layer = 2
	if node_name.begins_with("Material"):
		var types: Array[String] = ["ice", "powder", "packed_snow", "rock"]
		body.set_meta("surf_surface", types[node_name.trim_prefix("Material").to_int()])
	body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.5
	visual.material_override = material
	body.add_child(visual)
	add_child(body)

func _add_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.45, 0.72, 0.91)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.82, 0.9, 1)
	environment.ambient_light_energy = 0.75
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)

func _build_lab_geometry() -> void:
	var ice := Color(0.23, 0.68, 0.88)
	_add_static_box("Snowfield", Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(80, 1, 120))
	_add_static_box("StartDeck", Vector3(0, 8, 15), Vector3.ZERO, Vector3(10, 0.6, 8), Color(0.15, 0.35, 0.52))
	# Descend toward negative Z, then transfer to banked ice surfaces.
	_add_static_box("LaunchRamp", Vector3(0, 4.1, 2), Vector3(-24, 0, 0), Vector3(10, 0.4, 20), ice)
	_add_static_box("BankLeft", Vector3(-7, 2.7, -16), Vector3(0, 0, -38), Vector3(8, 0.4, 20), ice)
	_add_static_box("BankRight", Vector3(7, 2.7, -16), Vector3(0, 0, 38), Vector3(8, 0.4, 20), ice)
	_add_static_box("Transfer", Vector3(0, 1.8, -31), Vector3(-18, 0, 0), Vector3(8, 0.4, 10), ice)
	_add_static_box("Landing", Vector3(0, 0.4, -43), Vector3.ZERO, Vector3(12, 0.8, 10), Color(0.15, 0.35, 0.52))
	for x in [-5.0, 5.0]:
		_add_static_box("FinishPost", Vector3(x, 2.5, -46), Vector3.ZERO, Vector3(0.5, 5, 0.5), Color(0.95, 0.44, 0.16))
	_add_static_box("FinishBanner", Vector3(0, 5, -46), Vector3.ZERO, Vector3(10.5, 0.5, 0.5), Color(0.95, 0.44, 0.16))

func _build_test_stations() -> void:
	var ice := Color(0.23, 0.68, 0.88)
	_add_static_box("Acceleration", Vector3(100, 0, -20), Vector3.ZERO, Vector3(12, 1, 100), ice)
	_add_static_box("SlopeDeck", Vector3(140, 14.5, 20), Vector3.ZERO, Vector3(28, 1, 8))
	for i in range(5):
		var angle: float = 15.0 + i * 15.0
		var length: float = 14.0
		var x: float = 128.0 + i * 6.0
		_add_static_box("Slope%d" % i, Vector3(x, 15.0 - sin(deg_to_rad(angle)) * length * 0.5, 16.0 - cos(deg_to_rad(angle)) * length * 0.5), Vector3(-angle, 0, 0), Vector3(5, 0.4, length), ice)
	for i in range(17):
		var a: float = deg_to_rad(-64.0 + i * 8.0)
		var radius: float = 12.0
		_add_static_box("Pipe%d" % i, Vector3(180.0 + radius * sin(a), 10.0 + radius * (1.0 - cos(a)), -12), Vector3(0, 0, rad_to_deg(a)), Vector3(1.75, 0.4, 76), ice)
	_add_static_box("TransferStart", Vector3(220, 20, 20), Vector3.ZERO, Vector3(10, 1, 8))
	_add_static_box("TransferLaunch", Vector3(220, 15, 5), Vector3(-25, 0, 0), Vector3(10, 0.5, 24), ice)
	_add_static_box("TransferLip", Vector3(220, 10.5, -9), Vector3(12, 0, 0), Vector3(10, 0.5, 7), ice)
	_add_static_box("TransferCatch", Vector3(220, 6, -29), Vector3(-18, 0, 0), Vector3(12, 0.5, 20), ice)
	var colors: Array[Color] = [ice, Color.WHITE, Color(0.7, 0.8, 0.85), Color(0.4, 0.4, 0.4)]
	for i in range(4):
		_add_static_box("Material%d" % i, Vector3(254 + i * 4, 0, -15), Vector3.ZERO, Vector3(4, 1, 80), colors[i])
	_add_static_box("SpeedTrack", Vector3(300, 0, -65), Vector3.ZERO, Vector3(16, 1, 190), ice)
	_add_static_box("SpeedWall", Vector3(300, 3, -145), Vector3.ZERO, Vector3(16, 6, 1), Color(0.95, 0.44, 0.16))

func _select_station(index: int) -> void:
	station = posmod(index, stations.size())
	penguin.global_position = stations[station]
	penguin.reset_movement()
	peak_speed = 0.0
	camera_rig.current_yaw = 0.0
	camera_rig.global_position = penguin.global_position + Vector3(0, 4, 7)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and penguin != null:
		if event.keycode == KEY_F6:
			_select_station(station + 1)
		elif event.keycode == KEY_F5:
			_select_station(station - 1)
		elif event.keycode == KEY_F7 and station == 6:
			penguin.set_velocity_vector(Vector3(0, 0, -60))

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_4:
		get_tree().change_scene_to_file("res://scenes/maps/course_04_mountain_pass.tscn")

func _process(delta: float) -> void:
	_frame_update_fps(delta)
	_update_debug_label()

	if Input.is_action_just_pressed("restart") or penguin.global_position.y < -15.0:
		_select_station(station)
		return

	if Input.is_action_just_pressed("pause"):
		var mode: int = camera_rig.mode
		mode = (mode + 1) % 3
		if mode == 0:
			camera_rig.mode = GameCamera.CameraMode.THIRD_PERSON
		elif mode == 1:
			camera_rig.mode = GameCamera.CameraMode.FIRST_PERSON
		else:
			camera_rig.mode = GameCamera.CameraMode.SURF_CAM

func _frame_update_fps(delta: float) -> void:
	frame_time_sum += delta
	frame_count += 1
	if frame_time_sum >= 0.5:
		fps = frame_count / frame_time_sum
		frame_time_sum = 0.0
		frame_count = 0

func _update_debug_label() -> void:
	if penguin == null or debug_label == null:
		return
	var vel: Vector3 = penguin.velocity
	var speed: float = vel.length()
	peak_speed = maxf(peak_speed, speed)
	var h_speed: float = Vector3(vel.x, 0, vel.z).length()
	var state_name: String = ""
	var ms: SurfMovementController.MovementState = penguin.movement_state
	if ms == SurfMovementController.MovementState.GROUND:
		state_name = "GROUND"
	elif ms == SurfMovementController.MovementState.SURF:
		state_name = "SURF"
	else:
		state_name = "AIR"
	var normal: Vector3 = penguin.floor_normal
	var physics_fps: float = Engine.physics_ticks_per_second
	var text: String = ""
	text += "Penguin Peaks — Physics Laboratory\n"
	text += "================================\n"
	text += "Station: %s (%d/%d)\n" % [station_names[station], station + 1, stations.size()]
	text += "Peak: %.1f km/h | Landing: %.0f%%\n" % [peak_speed * 3.6, penguin.landing_quality * 100.0]
	text += "Velocity:    (%.2f, %.2f, %.2f)\n" % [vel.x, vel.y, vel.z]
	text += "Speed (m/s): %.2f  (H: %.2f)\n" % [speed, h_speed]
	text += "State:       %s\n" % [state_name]
	text += "Surface N:   (%.2f, %.2f, %.2f)\n" % [normal.x, normal.y, normal.z]
	text += "Collisions:  %d\n" % [penguin.collision_count]
	text += "Physics FPS: %.0f / %.0f\n" % [fps, physics_fps]
	text += "FPS:         %.1f\n" % [Engine.get_frames_per_second()]
	text += "\n"
	text += "WASD = move   Space = jump   R = restart   4 = Mountain Pass\n"
	text += "Surface: %s | Flipper: %s\n" % [penguin.surface_type, "ready" if penguin.flipper_available else "used"]
	text += "Shift = dive/tuck | F = air correction\n"
	text += "F5/F6 = station | F7 = 60 m/s speed test\n"
	text += "P = camera mode   Mouse = look   Esc = pause / courses\n"
	debug_label.text = text

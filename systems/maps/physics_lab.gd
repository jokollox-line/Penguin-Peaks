extends Node3D

var penguin: SurfMovementController
var camera_rig: GameCamera
var debug_label: Label
var frame_time_sum: float = 0.0
var frame_count: int = 0
var fps: float = 0.0

func _ready() -> void:
	penguin = _spawn_penguin()
	camera_rig = _spawn_camera()
	debug_label = _create_debug_overlay()
	_build_lab_geometry()

func _spawn_penguin() -> SurfMovementController:
	var scene: PackedScene = load("res://scenes/player/penguin.tscn")
	var instance: Node = scene.instantiate()
	add_child(instance)
	var controller: SurfMovementController = instance as SurfMovementController
	controller.global_position = Vector3(0, 6, 0)
	controller.reset_movement()
	return controller

func _spawn_camera() -> GameCamera:
	var cam: GameCamera = GameCamera.new()
	add_child(cam)
	cam.target = penguin
	cam.mode = GameCamera.CameraMode.THIRD_PERSON
	cam.global_position = Vector3(0, 2, 0)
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
	label.add_theme_constant_override("font_size", 13)
	layer.add_child(label)
	return label

func _add_static_box(name: String, position: Vector3, rotation_deg: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = name
	body.global_position = position
	body.global_rotation_degrees = rotation_deg
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

func _add_ramp(name: String, position: Vector3, angle_deg: float, length: float, width: float, thickness: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = name
	body.global_position = position
	body.global_rotation_degrees = Vector3(angle_deg, 0.0, 0.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(width, thickness, length)
	shape.shape = box
	body.add_child(shape)
	add_child(body)

func _build_lab_geometry() -> void:
	# 1. Flat ground
	_add_static_box("FlatGround", Vector3(0, -0.5, 0), Vector3(0, 0, 0), Vector3(60, 1, 60))

	# Approach platform
	_add_static_box("Approach", Vector3(0, 0.5, -8), Vector3(0, 0, 0), Vector3(8, 1, 6))

	# 2. Straight angled surf ramp (35 deg)
	_add_ramp("StraightRamp", Vector3(0, 0.6, -2), 35.0, 12, 6, 0.4)

	# 3. Opposing surf ramps (face each other)
	_add_ramp("OpposingRampA", Vector3(-9, 0.6, 2), 35.0, 10, 5, 0.4)
	_add_ramp("OpposingRampB", Vector3(9, 0.6, 2), -35.0, 10, 5, 0.4)

	# 4. Ramp-to-ramp transfers (gap between)
	_add_ramp("TransferRampA", Vector3(-4, 0.6, 6), 30.0, 8, 5, 0.4)
	_add_ramp("TransferRampB", Vector3(4, 0.6, 10), 30.0, 8, 5, 0.4)

	# 5. Curved ramps (series of boxes approximating a curve)
	var curve_count: int = 6
	for i in range(curve_count):
		var t: float = i / (curve_count - 1)
		var angle: float = lerp(0.0, 50.0, t)
		var z: float = -12 + t * 10
		var y: float = 0.5 + t * 2.5
		_add_ramp("CurveRamp_%d" % [i], Vector3(0, y, z), angle, 2.5, 4, 0.4)

	# 6. Narrow landing platforms
	_add_static_box("NarrowPlatform", Vector3(12, 2.5, 0), Vector3(0, 0, 0), Vector3(1.2, 0.4, 1.2))
	_add_static_box("NarrowPlatform2", Vector3(14, 3.2, 2), Vector3(0, 0, 0), Vector3(1.2, 0.4, 1.2))

	# 7. Vertical drop area
	_add_static_box("DropPlatform", Vector3(-12, 4, -4), Vector3(0, 0, 0), Vector3(4, 0.4, 4))
	_add_static_box("DropFloor", Vector3(-12, -6, -4), Vector3(0, 0, 0), Vector3(8, 1, 8))

	# 8. High-speed collision wall
	_add_static_box("SpeedWall", Vector3(0, 3, 18), Vector3(0, 0, 0), Vector3(20, 6, 1))

	# 9. Adjacent ramp seams (two ramps meeting at an edge)
	_add_ramp("SeamRampA", Vector3(-6, 0.6, -6), 30.0, 8, 5, 0.4)
	_add_ramp("SeamRampB", Vector3(-2, 0.6, -6), -30.0, 8, 5, 0.4)

	# 10. Miniature surf course (sequence)
	_add_ramp("CourseRamp1", Vector3(20, 0.6, -4), 25.0, 10, 5, 0.4)
	_add_ramp("CourseRamp2", Vector3(26, 2.5, 0), 25.0, 10, 5, 0.4)
	_add_ramp("CourseRamp3", Vector3(32, 4.5, 4), 20.0, 8, 5, 0.4)

	# Finish gate marker
	var finish: StaticBody3D = StaticBody3D.new()
	finish.name = "FinishGate"
	finish.global_position = Vector3(36, 1, 8)
	var fshape: CollisionShape3D = CollisionShape3D.new()
	var fbox: BoxShape3D = BoxShape3D.new()
	fbox.size = Vector3(2, 2, 0.4)
	fshape.shape = fbox
	finish.add_child(fshape)
	add_child(finish)

func _process(delta: float) -> void:
	_frame_update_fps(delta)
	_update_debug_label()

	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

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
	var physics_fps: float = ProjectSettings.get_setting("physics/common/physics_fps")
	var text: String = ""
	text += "Penguin Peaks — Physics Laboratory\n"
	text += "================================\n"
	text += "Velocity:    (%.2f, %.2f, %.2f)\n" % [vel.x, vel.y, vel.z]
	text += "Speed:       %.2f  (H: %.2f)\n" % [speed, h_speed]
	text += "State:       %s\n" % [state_name]
	text += "Surface N:   (%.2f, %.2f, %.2f)\n" % [normal.x, normal.y, normal.z]
	text += "Collisions:  %d\n" % [penguin.collision_count]
	text += "Physics FPS: %.0f / %.0f\n" % [fps, physics_fps]
	text += "FPS:         %.1f\n" % [Engine.get_frames_per_second()]
	text += "\n"
	text += "WASD = move   Space = jump   R = restart\n"
	text += "P = toggle camera mode   Mouse = look\n"
	debug_label.text = text

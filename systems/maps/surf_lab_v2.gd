class_name SurfTransferLab extends Node3D
## A measured, original surf line, independent of the persistent mountain registry.
## Each strip is a single mesh with matching collision. The gap has no floor.
const START := Vector3(0, 24.9, 2)
const GAP_START := -36.0
const GAP_END := -44.0
const FINISH_Z := -74.0
var penguin: SurfMovementController
var camera_rig: GameCamera
var peak_speed := 0.0
var hud: Label
var completed := false
var resets := 0

func _ready() -> void:
	# Row centers: x, height, z. Cross-bank slopes and half width are separate.
	_add_ribbon("ApproachAndLaunch", [
		Vector3(0, 24, 5), Vector3(0, 24, -4), Vector3(0, 23.8, -6),
		Vector3(0, 22.8, -8), Vector3(0, 20.8, -11), Vector3(0, 17.8, -15),
		Vector3(1, 14.8, -19), Vector3(1, 12.2, -23), Vector3(0, 10.6, -27),
		Vector3(0, 9.9, -30), Vector3(0, 9.9, -33), Vector3(0, 10.5, GAP_START)
	], [0.0, 0.0, 0.06, 0.14, 0.24, 0.32, 0.34, 0.25, 0.12, 0.0, 0.0, 0.0], 10.0, Color(0.35, 0.72, 0.86))
	_add_ribbon("CatchAndRunout", [
		Vector3(-1, 10.6, GAP_END), Vector3(-1, 10.2, -48), Vector3(-1, 6.8, -53),
		Vector3(0, 3.4, -58), Vector3(0, 0.6, -62), Vector3(0, 0.0, -66),
		Vector3(0, 0.0, -93)
	], [0.0, -0.06, -0.23, -0.30, -0.16, 0.0, 0.0], 14.0, Color(0.33, 0.64, 0.79))
	_add_light()
	# Non-colliding cliff silhouettes emphasize the physical gap without adding hidden floor.
	for i in range(7):
		_make_peak(Vector3(-32 - i * 6, -19, 8 - i * 15), 14.0 + i % 3 * 5, 28.0 + i % 3 * 8)
		_make_peak(Vector3(38 + i * 4, -19, -4 - i * 15), 13.0 + i % 3 * 4, 33.0 + i % 3 * 7)
	_make_marker(Vector3(-9.2, 10.5, GAP_START), Color(0.98, 0.55, 0.16))
	_make_marker(Vector3(9.2, 10.5, GAP_START), Color(0.98, 0.55, 0.16))
	_make_marker(Vector3(-12, 0, FINISH_Z), Color(0.25, 0.92, 0.72))
	_make_marker(Vector3(12, 0, FINISH_Z), Color(0.25, 0.92, 0.72))
	penguin = preload("res://scenes/player/penguin.tscn").instantiate() as SurfMovementController
	add_child(penguin)
	penguin.position = START
	camera_rig = GameCamera.new()
	camera_rig.target = penguin
	add_child(camera_rig)
	penguin.aim_node = camera_rig
	camera_rig.position = START + Vector3(0, 4, 7)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(24, 20)
	hud.add_theme_font_size_override("font_size", 19)
	hud.add_theme_color_override("font_shadow_color", Color(0.04, 0.11, 0.2))
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hud)
	var nav := PlaytestNavigation.new()
	nav.name = "PlaytestNavigation"
	add_child(nav)

func _add_ribbon(label: String, centers: Array[Vector3], banks: Array[float], half_width: float, color: Color) -> void:
	assert(centers.size() == banks.size())
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Sample the ruled strip across the width, with shared vertices and continuous edges.
	for i in range(centers.size() - 1):
		for lane in range(8):
			var a := -half_width + float(lane) * half_width / 4.0
			var b := a + half_width / 4.0
			var p := centers[i] + Vector3(a, a * banks[i], 0)
			var q := centers[i] + Vector3(b, b * banks[i], 0)
			var r := centers[i + 1] + Vector3(a, a * banks[i + 1], 0)
			var s := centers[i + 1] + Vector3(b, b * banks[i + 1], 0)
			var tint := color.lightened(0.15) if lane == 0 or lane == 7 else color
			for vertex in [p, r, q, q, r, s]:
				surface.set_color(tint)
				surface.add_vertex(vertex)
	surface.generate_normals()
	var mesh := surface.commit()
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 2
	body.collision_mask = 1
	body.set_meta("surf_surface", "ice")
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.56
	visual.material_override = material
	body.add_child(visual)
	add_child(body)

func _add_light() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.52, 0.72, 0.88)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.82, 0.92, 1.0)
	environment.ambient_light_energy = 0.78
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

func _make_peak(center: Vector3, radius: float, height: float) -> void:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 5
	node.mesh = mesh
	node.position = center
	node.rotation.y = center.x * 0.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.82, 0.9)
	node.material_override = mat
	add_child(node)

func _make_marker(location: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.3, 2.6, 0.3)
	node.mesh = mesh
	node.position = location + Vector3.UP * 1.3
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	node.material_override = material
	add_child(node)

func reset_run() -> void:
	resets += 1
	penguin.position = START
	penguin.reset_movement()
	camera_rig.current_yaw = 0.0
	camera_rig.current_pitch = deg_to_rad(camera_rig.pitch)
	camera_rig.position = START + Vector3(0, 4, 7)
	peak_speed = 0.0
	completed = false

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart") or penguin.position.y < -15.0 or penguin.position.z < -97.0:
		reset_run()
		return
	peak_speed = maxf(peak_speed, penguin.velocity.length())
	if penguin.position.z <= FINISH_Z and penguin.grounded:
		completed = true
	var status := "LINE COMPLETE — R to retry" if completed else "Ride the bank → clear the gap → catch the lower slope"
	hud.text = "SURF LAB 2.0  |  Transfer line\n%s\n%s  ·  %.1f km/h  ·  peak %.1f km/h\nWASD / mouse  ·  Space jump  ·  R reset  ·  Esc menu" % [status, SurfMovementController.MovementState.keys()[penguin.movement_state], penguin.velocity.length() * 3.6, peak_speed * 3.6]

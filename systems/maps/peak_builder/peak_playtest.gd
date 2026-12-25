class_name PeakWorldPlaytest extends Node3D
const LIGHTING := preload("res://assets/environments/lighting/sunny_alpine.tscn")
const PLAYER := preload("res://scenes/player/penguin.tscn")
const EDITOR := "res://scenes/maps/peak_builder/editor.tscn"
var data: PeakWorldDefinition
var world: PeakWorldMesh
var penguin: SurfMovementController
var camera: GameCamera
var lane := 0
var hud: Label
var start_time := -1.0
var elapsed := 0.0
var previous_z := 0.0
var finished := false
var roam_spawn := Vector3.INF

func _ready() -> void:
	data = PeakWorldDefinition.current_world()
	PeakWorldDefinition.working = data.copy_world()
	lane = clampi(PeakWorldDefinition.play_route,0,data.routes.size()-1)
	roam_spawn = PeakWorldDefinition.roam_spawn
	add_child(LIGHTING.instantiate())
	world = PeakWorldMesh.new()
	add_child(world)
	world.build(data,true)
	penguin = PLAYER.instantiate() as SurfMovementController
	penguin.position = _spawn_position()
	add_child(penguin)
	camera = GameCamera.new()
	camera.target = penguin
	camera.yaw = 180.0
	camera.position = penguin.position+Vector3(0,4,-7)
	add_child(camera)
	penguin.aim_node = camera
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(16,16)
	hud.add_theme_font_size_override("font_size",18)
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x",2)
	hud.add_theme_constant_override("shadow_offset_y",2)
	layer.add_child(hud)
	_reset(lane)

func _spawn_position() -> Vector3:
	var surface_point := roam_spawn if roam_spawn.is_finite() else data.route_point(lane,float(data.routes[lane].anchor.y),0.0)
	return surface_point+Vector3.UP*0.75

func _reset(index: int) -> void:
	lane = clampi(index,0,data.routes.size()-1)
	penguin.position = _spawn_position()
	penguin.reset_movement()
	camera.position = penguin.position+Vector3(0,4,-7)
	camera.current_yaw = PI
	camera.current_pitch = deg_to_rad(-18.0)
	start_time = -1.0
	elapsed = 0.0
	finished = false
	previous_z = penguin.position.z

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		PeakWorldDefinition.play_route = lane
		get_tree().change_scene_to_file(EDITOR)
	elif event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_reset(lane)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_9 and event.keycode-KEY_1<data.routes.size():
			roam_spawn = Vector3.INF
			PeakWorldDefinition.roam_spawn = Vector3.INF
			_reset(event.keycode-KEY_1)

func _physics_process(delta: float) -> void:
	if penguin == null:
		return
	var p := penguin.position
	if p.x<PeakWorldDefinition.X_MIN-3 or p.x>PeakWorldDefinition.X_MAX+3 or p.z<PeakWorldDefinition.Z_MIN-3 or p.z>PeakWorldDefinition.Z_MAX+3 or p.y<-10:
		_reset(lane)
		return
	# Free roam is always permitted. Only a run within its marked lane is timed.
	# Cross the start plane of any route in the registry; no fixed summit grid.
	for candidate in range(data.routes.size()):
		var gate := float(data.routes[candidate].anchor.y)+3.0
		if previous_z<gate and p.z>=gate and _inside_route(candidate,p):
			lane=candidate
			start_time=0.0
			elapsed=0.0
			finished=false
			break
	var route := data.routes[lane]
	var inside := _inside_route(lane,p)
	if start_time>=0.0 and not finished:
		if not inside or p.z<route.anchor.y:
			start_time=-1.0
		else:
			elapsed+=delta
			if p.z>=route.anchor.y+route.length_m()-4.0:
				finished=true
	previous_z=p.z
	var result := "Free roam" if start_time<0 else ("Finish %.2fs" % elapsed if finished else "Run %.2fs" % elapsed)
	hud.text = "PEAK BUILDER PLAYTEST  ·  Route seed %s  ·  %s\nRoute %d  |  WASD move · Mouse look · Space jump · R reset spawn\n1–9 course starts · Esc return to editor" % [str(data.routes[lane].course_seed) if data.routes[lane].course_seed > 0 else "legacy",result,lane+1]

func _inside_route(index: int,point: Vector3) -> bool:
	if point.z<data.routes[index].anchor.y or point.z>data.routes[index].anchor.y+data.routes[index].length_m()+1.0:
		return false
	return point.x>=data.route_point(index,point.z,-1).x-0.8 and point.x<=data.route_point(index,point.z,1).x+0.8

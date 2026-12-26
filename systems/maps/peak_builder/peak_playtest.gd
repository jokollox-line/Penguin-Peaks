class_name PeakWorldPlaytest extends Node3D
const LIGHTING := preload("res://assets/environments/lighting/alpine_surf.tscn")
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
var transfer_air_seen := false
var transfer_crossed := false
var wave_gap_index := 0
var wave_air_seen := false
var wave_bank_index := 0
var wave_failure := ""
var roam_spawn := Vector3.INF
var summit_descent := false
var river_reached := false
var descent_elapsed := 0.0
var reset_count := 0
var alpine_audio: Dictionary = {}

func _ready() -> void:
	data = PeakWorldDefinition.current_world()
	PeakWorldDefinition.working = data.copy_world()
	lane = clampi(PeakWorldDefinition.play_route,0,data.routes.size()-1)
	roam_spawn = PeakWorldDefinition.roam_spawn
	summit_descent=PeakWorldDefinition.summit_descent
	var lighting := LIGHTING.instantiate()
	add_child(lighting)
	var environment_node := lighting.get_node("WorldEnvironment") as WorldEnvironment
	# Gentle atmospheric distance haze on the large runtime range only.
	environment_node.environment=environment_node.environment.duplicate() as Environment
	environment_node.environment.fog_enabled=true
	environment_node.environment.fog_light_color=Color(0.73,0.88,0.95)
	environment_node.environment.fog_density=0.000065
	environment_node.environment.fog_height=320.0
	environment_node.environment.fog_height_density=0.0015
	environment_node.environment.fog_sky_affect=0.35
	environment_node.environment.fog_sun_scatter=0.12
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
	camera.camera.far=36000.0
	_add_alpine_weather()
	_add_valley_clouds()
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
	_setup_alpine_audio()
	_reset(lane)

func _spawn_position() -> Vector3:
	if summit_descent:
		return PeakRangeTerrain.summit()+Vector3.UP*0.75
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
	river_reached=false
	descent_elapsed=0.0
	transfer_air_seen = false
	transfer_crossed = false
	wave_gap_index=0
	wave_air_seen=false
	wave_bank_index=0
	wave_failure=""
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
			summit_descent=false
			PeakWorldDefinition.summit_descent=false
			roam_spawn = Vector3.INF
			PeakWorldDefinition.roam_spawn = Vector3.INF
			_reset(event.keycode-KEY_1)

func _physics_process(delta: float) -> void:
	if penguin == null:
		return
	var p := penguin.position
	_update_alpine_audio(delta)
	if p.x<PeakWorldDefinition.X_MIN-3 or p.x>PeakWorldDefinition.X_MAX+3 or p.z<PeakWorldDefinition.Z_MIN-3 or p.z>PeakWorldDefinition.Z_MAX+3 or p.y<-10:
		reset_count+=1
		_reset(lane)
		return
	if summit_descent:
		if not river_reached:
			descent_elapsed+=delta
			if penguin.grounded and PeakRangeTerrain.river_reached(p):
				river_reached=true
		var remaining := maxf(0.0,PeakRangeTerrain.river_z(p.x)-PeakRangeTerrain.RIVER_HALF_WIDTH-p.z)
		var objective := "FROZEN RIVER REACHED!  ·  %.0fs descent" % descent_elapsed if river_reached else "Ski to the frozen river  ·  %.2f km downhill" % (remaining/1000.0)
		hud.text="PENGUIN PEAK  |  10 × 10 km  ·  %s\n%.0f m elevation  ·  %.1f km/h\nWASD · Space jump · R summit · Esc mountain map" % [objective,p.y,penguin.velocity.length()*3.6]
		previous_z=p.z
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
			transfer_air_seen=false
			transfer_crossed=false
			wave_gap_index=0
			wave_air_seen=false
			wave_bank_index=0
			wave_failure=""
			break
	var route := data.routes[lane]
	var inside := _inside_route(lane,p)
	if start_time>=0.0 and not finished:
		if not inside or p.z<route.anchor.y:
			start_time=-1.0
		else:
			# An authored transfer requires an airborne crossing above the ravine.
			# Falling to the gully is free-roam recovery, never a valid timed shortcut.
			if route.is_frozen_waves():
				_validate_wave_gap(p)
				if start_time>=0:
					_validate_wave_bank(p)
			elif route.is_transfer():
				_validate_transfer(route,p)
			if start_time>=0.0:
				elapsed+=delta
				if p.z>=route.anchor.y+route.length_m()-4.0:
					finished=(wave_gap_index==FrozenWavesProfile.GAPS.size() and wave_bank_index==FrozenWavesProfile.BANK_GATES.size()) if route.is_frozen_waves() else (not route.is_transfer() or transfer_crossed)
					if not finished:
						start_time=-1.0
	previous_z=p.z
	var result := "Free roam" if start_time<0 else ("Finish %.2fs" % elapsed if finished else "Run %.2fs" % elapsed)
	if route.is_frozen_waves():
		if start_time>=0:
			result+="  ·  Banks %d/%d  ·  Transfers %d/%d" % [wave_bank_index,FrozenWavesProfile.BANK_GATES.size(),wave_gap_index,FrozenWavesProfile.GAPS.size()]
			if not finished and wave_bank_index<FrozenWavesProfile.BANK_GATES.size():
				result+="  ·  Next bank %.0fm" % maxf(0.0,FrozenWavesProfile.bank_gate_z(wave_bank_index)-p.z)
		elif not wave_failure.is_empty():
			result+="  ·  "+wave_failure
	hud.text = "%s  ·  Route seed %s  ·  %s\n%.1f km/h  |  WASD move · Mouse look · Space jump · R reset spawn\n1–9 course starts · Esc return to mountain map" % [data.routes[lane].display_name(),str(data.routes[lane].course_seed) if data.routes[lane].course_seed > 0 else "legacy",result,penguin.velocity.length()*3.6]

func _validate_wave_bank(p: Vector3) -> void:
	if wave_bank_index>=FrozenWavesProfile.BANK_GATES.size():
		return
	var z := FrozenWavesProfile.bank_gate_z(wave_bank_index)
	if previous_z<z and p.z>=z:
		if absf(p.x-FrozenWavesProfile.bank_gate_x(wave_bank_index))>FrozenWavesProfile.BANK_GATE_RADIUS:
			wave_failure="Missed bank %d · R retry" % (wave_bank_index+1)
			start_time=-1.0
		else:
			wave_bank_index+=1

func _validate_wave_gap(p: Vector3) -> void:
	if wave_gap_index>=FrozenWavesProfile.GAPS.size():
		return
	var launch := FrozenWavesProfile.gap_launch_z(wave_gap_index)
	var catch := FrozenWavesProfile.gap_catch_z(wave_gap_index)
	var lip_y := data.route_point(lane,launch,0.0).y
	if p.z>launch+0.6 and p.z<catch-0.6:
		if p.y<lip_y-5.0 or penguin.grounded:
			wave_failure="Missed transfer %d · R retry" % (wave_gap_index+1)
			start_time=-1.0
		else:
			wave_air_seen=true
	if previous_z<catch and p.z>=catch:
		if not wave_air_seen or p.y<lip_y-5.0:
			wave_failure="Missed transfer %d · R retry" % (wave_gap_index+1)
			start_time=-1.0
		else:
			wave_gap_index+=1
			wave_air_seen=false

func _validate_transfer(route: PeakRoute,p: Vector3) -> void:
	var launch := route.anchor.y+12.0+ParametricCourseModule.GAP_START
	var catch := route.anchor.y+12.0+ParametricCourseModule.GAP_END
	var lip_y := data.route_point(lane,launch,0.0).y
	if p.z>launch+0.6 and p.z<catch-0.6:
		if p.y<lip_y-3.0 or penguin.grounded:
			start_time=-1.0
		else:
			transfer_air_seen=true
	if previous_z<catch and p.z>=catch:
		transfer_crossed=transfer_air_seen and p.y>=lip_y-3.0
		if not transfer_crossed:
			start_time=-1.0

func _inside_route(index: int,point: Vector3) -> bool:
	if point.z<data.routes[index].anchor.y or point.z>data.routes[index].anchor.y+data.routes[index].length_m()+1.0:
		return false
	return point.x>=data.route_point(index,point.z,-1).x-0.8 and point.x<=data.route_point(index,point.z,1).x+0.8

# Local camera-following snow: bounded particle budget, no physics influence.
func _add_alpine_weather() -> void:
	var snow := GPUParticles3D.new()
	snow.name="WindborneSnow"
	snow.amount=420
	snow.lifetime=5.0
	snow.visibility_aabb=AABB(Vector3(-32,-24,-32),Vector3(64,48,64))
	snow.local_coords=false
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents=Vector3(22,9,22)
	motion.direction=Vector3(1,-0.25,0.3)
	motion.spread=22.0
	motion.initial_velocity_min=2.0
	motion.initial_velocity_max=5.0
	motion.gravity=Vector3(0,-0.45,0)
	motion.scale_min=0.4
	motion.scale_max=1.2
	snow.process_material=motion
	var flake := QuadMesh.new()
	flake.size=Vector2(0.055,0.055)
	var material := StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color=Color(0.91,0.96,1.0)
	flake.material=material
	snow.draw_pass_1=flake
	camera.add_child(snow)
	snow.position=Vector3(0,5,0)
	snow.emitting=true

# Soft visual cloud banks, deliberately outside the playable footprint.
func _add_valley_clouds() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = 1.0-smoothstep(0.25,1.0,length(p));
	float wisps = 0.75+0.15*sin(p.x*11.0+p.y*5.0+TIME*0.025)+0.1*cos(p.y*13.0-p.x*4.0);
	ALBEDO = vec3(0.83,0.91,0.96);
	ALPHA = edge*wisps*0.24;
}
"""
	var material := ShaderMaterial.new()
	material.shader=shader
	var rng := RandomNumberGenerator.new()
	rng.seed=41762
	for i in range(24):
		var angle := TAU*float(i)/24.0
		var distance := rng.randf_range(8200.0,12500.0)
		var cloud := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size=Vector2(rng.randf_range(1800.0,3600.0),rng.randf_range(900.0,1800.0))
		cloud.mesh=plane
		cloud.material_override=material
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		cloud.position=Vector3(cos(angle)*distance,rng.randf_range(360.0,720.0),sin(angle)*distance)
		cloud.rotation.y=angle

# Optional licensed audio assets. Missing clips never block gameplay.
func _setup_alpine_audio() -> void:
	for key in ["wind","forest","ice","river","surf"]:
		var path := "res://assets/audio/alpine/%s.ogg" % key
		if not ResourceLoader.exists(path):
			continue
		var clip := load(path) as AudioStreamOggVorbis
		if clip==null:
			continue
		clip=clip.duplicate() as AudioStreamOggVorbis
		clip.loop=true
		var player := AudioStreamPlayer.new()
		player.name="Ambience_"+key
		player.stream=clip
		player.volume_db=-60.0
		add_child(player)
		player.play()
		alpine_audio[key]=player

func _update_alpine_audio(delta: float) -> void:
	if alpine_audio.is_empty():
		return
	var p := penguin.position
	var speed := penguin.velocity.length()
	var altitude := smoothstep(200.0,1500.0,p.y)
	var river := 1.0-smoothstep(100.0,400.0,PeakRangeTerrain.river_distance(p.x,p.z))
	var forest := (1.0-smoothstep(100.0,300.0,p.y))*(1.0-river)
	var targets := {
		"wind": lerpf(0.10,0.65,altitude)+0.15*smoothstep(5.0,30.0,speed),
		"forest": forest*0.25,
		"ice": (1.0-forest)*0.12,
		"river": river*0.30,
		"surf": smoothstep(2.0,28.0,speed)*0.55 if penguin.grounded else 0.0
	}
	for key in alpine_audio:
		var player := alpine_audio[key] as AudioStreamPlayer
		var target := linear_to_db(maxf(0.001,float(targets[key])))
		player.volume_db=lerpf(player.volume_db,target,1.0-exp(-delta*3.0))
		if key=="surf":
			player.pitch_scale=lerpf(0.85,1.25,smoothstep(2.0,30.0,speed))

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
var loading := true
var loader: PeakLoadingScreen
# Headless tests retain the synchronous entry point unless explicitly testing the loader.
static var force_responsive_loading := false
signal world_ready
var start_time := -1.0
var elapsed := 0.0
var previous_z := 0.0
var finished := false
# Separate local mountain-record state from the existing Great Descent record.
static var race_record_directory := PeakRaceRecords.DEFAULT_DIRECTORY
var race_record_key := ""
var race_best: Dictionary = {}
var race_samples := PackedVector3Array()
var race_splits: Array[float] = []
var race_peak_speed := 0.0
var race_sample_clock := 0.0
var race_attempt_active := false
var race_new_best := false
var race_split_delta := 0.0
var junction_graph: PeakRouteGraph
var junction_path := ""
var junction_index := 0
var junction_failure := ""
var transfer_air_seen := false
var transfer_crossed := false
var transfer_index := 0
var transfer_failure := ""
var transfer_starts := PackedFloat32Array()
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
var trick_visual: Node3D
var trick_axis := Vector3.ZERO
var trick_progress := 0.0
var trick_pending := 0
var trick_types: Array[String] = []
var freestyle_best := 0
const FREESTYLE_RECORD_PATH := "user://great_descent_freestyle_v1.cfg"
var trick_name := ""
const TRICK_DURATION := 0.65
var freestyle_score := 0
var freestyle_airtime := 0.0
var freestyle_combo := 0
var freestyle_last_award := 0
var freestyle_airborne := false
var freestyle_armed := false
var freestyle_peak_speed := 0.0
var descent_peak_speed := 0.0
var descent_splits: Array[float] = []
var descent_best := INF
var descent_best_splits: Array[float] = []
var descent_split_delta := 0.0
var descent_new_best := false
const DESCENT_GOLD_SECONDS := 180.0
const DESCENT_SILVER_SECONDS := 210.0
const DESCENT_BRONZE_SECONDS := 260.0
var ghost_samples: Array[Vector3] = []
var ghost_best_samples: Array[Vector3] = []
var ghost: MeshInstance3D
var ghost_sample_clock := 0.0
const GHOST_INTERVAL := 0.1
const GHOST_MAX_SAMPLES := 36000
const DESCENT_RECORD_PATH := "user://great_descent_v1.cfg"
const DESCENT_SPLIT_FRACTIONS := [0.25, 0.5, 0.75]

func _ready() -> void:
	var responsive := DisplayServer.get_name() != "headless" or force_responsive_loading
	if responsive:
		loader = PeakLoadingScreen.new()
		add_child(loader)
		# Allow the overlay to draw before the first expensive build operation.
		await get_tree().process_frame
		await get_tree().process_frame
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
	if responsive:
		world.loading_progress.connect(loader.update_progress)
		await world.build_responsive(data,_spawn_position())
	else:
		world.build(data,true)
	penguin = PLAYER.instantiate() as SurfMovementController
	penguin.position = _spawn_position()
	if responsive:
		penguin.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(penguin)
	trick_visual=penguin.get_node_or_null("Visuals") as Node3D
	penguin.landing_evaluated.connect(_freestyle_landing)
	penguin.wall_hit.connect(_freestyle_wall_hit)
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
	if summit_descent:
		_load_descent_record()
		_load_freestyle_record()
	_create_descent_ghost()
	_reset(lane)
	if responsive:
		# Keep movement and timer stopped until collision has entered the physics world.
		await get_tree().physics_frame
		loader.update_progress(1.0,"Ready to slide!")
		await loader.finish()
		penguin.process_mode = Node.PROCESS_MODE_INHERIT
	loading = false
	world_ready.emit()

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
	descent_peak_speed=0.0
	descent_splits.clear()
	_clear_tricks()
	freestyle_score=0
	freestyle_combo=0
	freestyle_last_award=0
	freestyle_airtime=0.0
	freestyle_peak_speed=0.0
	freestyle_airborne=false
	freestyle_armed=false
	descent_split_delta=0.0
	descent_new_best=false
	ghost_samples.clear()
	ghost_samples.append(penguin.position)
	ghost_sample_clock=0.0
	if is_instance_valid(ghost):
		ghost.visible=false
	_reset_junction()
	_reset_race_record()
	transfer_air_seen = false
	transfer_crossed = false
	transfer_index = 0
	transfer_failure = ""
	transfer_starts = data.routes[lane].transfer_starts()
	wave_gap_index=0
	wave_air_seen=false
	wave_bank_index=0
	wave_failure=""
	previous_z = penguin.position.z

func _input(event: InputEvent) -> void:
	if loading:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		PeakWorldDefinition.play_route = lane
		get_tree().change_scene_to_file(EDITOR)
	elif event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_reset(lane)
	elif event is InputEventKey and event.pressed and not event.echo:
		if summit_descent and not river_reached and event.physical_keycode in [KEY_Q,KEY_E,KEY_T,KEY_Y]:
			_start_trick(event.physical_keycode)
		elif event.keycode in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
			_select_practice_route(posmod(lane+(-1 if event.keycode==KEY_BRACKETLEFT else 1),data.routes.size()))
		elif ((event.keycode>=KEY_1 and event.keycode<=KEY_9) or event.keycode==KEY_0) and (9 if event.keycode==KEY_0 else event.keycode-KEY_1)<data.routes.size():
			_select_practice_route(9 if event.keycode==KEY_0 else event.keycode-KEY_1)

func _select_practice_route(index: int) -> void:
	summit_descent=false
	PeakWorldDefinition.summit_descent=false
	roam_spawn=Vector3.INF
	PeakWorldDefinition.roam_spawn=Vector3.INF
	_reset(index)

func _physics_process(delta: float) -> void:
	if loading or penguin == null:
		return
	var p := penguin.position
	_update_alpine_audio(delta)
	if p.x<PeakWorldDefinition.X_MIN-3 or p.x>PeakWorldDefinition.X_MAX+3 or p.z<PeakWorldDefinition.Z_MIN-3 or p.z>PeakWorldDefinition.Z_MAX+3 or p.y<-10:
		reset_count+=1
		_reset(lane)
		return
	if summit_descent:
		if not river_reached:
			_update_freestyle(delta)
			_update_trick(delta)
			descent_elapsed+=delta
			_update_descent_ghost(p)
			descent_peak_speed=maxf(descent_peak_speed,penguin.velocity.length())
			var summit := PeakRangeTerrain.summit()
			var finish_z := PeakRangeTerrain.river_z(summit.x)-PeakRangeTerrain.RIVER_HALF_WIDTH
			while descent_splits.size()<DESCENT_SPLIT_FRACTIONS.size():
				var gate := lerpf(summit.z,finish_z,DESCENT_SPLIT_FRACTIONS[descent_splits.size()])
				if p.z<gate:
					break
				var split_index := descent_splits.size()
				descent_splits.append(descent_elapsed)
				if split_index<descent_best_splits.size():
					descent_split_delta=descent_elapsed-descent_best_splits[split_index]
			if penguin.grounded and PeakRangeTerrain.river_reached(p):
				river_reached=true
				if descent_splits.size()==DESCENT_SPLIT_FRACTIONS.size() and freestyle_score>freestyle_best:
					freestyle_best=freestyle_score
					_save_freestyle_record()
				if descent_splits.size()==DESCENT_SPLIT_FRACTIONS.size() and descent_elapsed<descent_best:
					descent_best=descent_elapsed
					descent_best_splits.assign(descent_splits)
					descent_new_best=true
					ghost_best_samples.clear()
					if ghost_samples.size()<GHOST_MAX_SAMPLES:
						ghost_best_samples.assign(ghost_samples)
					_save_descent_record()
				if is_instance_valid(ghost):
					ghost.visible=false
		var remaining := maxf(0.0,PeakRangeTerrain.river_z(p.x)-PeakRangeTerrain.RIVER_HALF_WIDTH-p.z)
		var objective := "FROZEN RIVER REACHED!  ·  %.0fs descent" % descent_elapsed if river_reached else "Ski to the frozen river  ·  %.2f km downhill" % (remaining/1000.0)
		hud.text="PENGUIN PEAK  |  10 × 10 km  ·  %s\n%.0f m elevation  ·  %.1f km/h\nWASD · Space jump · R summit · Esc mountain map" % [objective,p.y,penguin.velocity.length()*3.6]
		hud.text+="\nTHE GREAT DESCENT  ·  %.2fs  ·  Splits %d/3  ·  Peak %.1f km/h" % [descent_elapsed,descent_splits.size(),descent_peak_speed*3.6]
		if is_finite(descent_best):
			hud.text+="  ·  Personal best %.2fs" % descent_best
		if not descent_splits.is_empty() and not descent_best_splits.is_empty() and not descent_new_best:
			hud.text+="  ·  Split %+.2fs" % descent_split_delta
		if descent_new_best:
			hud.text+="  ·  NEW PERSONAL BEST!"
		if river_reached and descent_splits.size()==DESCENT_SPLIT_FRACTIONS.size():
			hud.text+="\n"+descent_medal(descent_elapsed)+"  ·  Summit to river completed"
		elif not river_reached:
			hud.text+="\nMedal targets: Gold 3:00 · Silver 3:30 · Bronze 4:20"
		hud.text+="\nFREESTYLE %d pts · Chain x%d · Last +%d · Q/E spin · T flip · Y roll" % [freestyle_score,freestyle_combo,freestyle_last_award]
		hud.text+=" · Best %d" % freestyle_best
		if not trick_name.is_empty():
			hud.text+=" · "+trick_name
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
			_reset_junction()
			_reset_race_record()
			if not summit_descent:
				race_attempt_active=true
				race_samples.append(p)
			transfer_air_seen=false
			transfer_crossed=false
			transfer_index=0
			transfer_failure=""
			transfer_starts=data.routes[lane].transfer_starts()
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
			elif route.is_junction():
				_validate_junction(route,p)
			elif not transfer_starts.is_empty():
				_validate_transfer(p)
			if start_time>=0.0:
				elapsed+=delta
				_capture_race(p)
				if p.z>=route.anchor.y+route.length_m()-4.0:
					finished=(wave_gap_index==FrozenWavesProfile.GAPS.size() and wave_bank_index==FrozenWavesProfile.BANK_GATES.size()) if route.is_frozen_waves() else (transfer_index==transfer_starts.size())
					if route.is_junction():
						finished=junction_index==5 and not junction_path.is_empty()
					if not finished:
						start_time=-1.0
					else:
						_finish_race_record()
	if start_time<0 or finished:
		race_attempt_active=false
		if is_instance_valid(ghost): ghost.hide()
	previous_z=p.z
	var result := "Free roam" if start_time<0 else ("Finish %.2fs" % elapsed if finished else "Run %.2fs" % elapsed)
	if route.is_frozen_waves():
		if start_time>=0:
			result+="  ·  Banks %d/%d  ·  Transfers %d/%d" % [wave_bank_index,FrozenWavesProfile.BANK_GATES.size(),wave_gap_index,FrozenWavesProfile.GAPS.size()]
			if not finished and wave_bank_index<FrozenWavesProfile.BANK_GATES.size():
				result+="  ·  Next bank %.0fm" % maxf(0.0,FrozenWavesProfile.bank_gate_z(wave_bank_index)-p.z)
		elif not wave_failure.is_empty():
			result+="  ·  "+wave_failure
	elif route.is_junction():
		if start_time>=0:
			result+="  ·  "+("Choose left or right" if junction_path.is_empty() else junction_path.capitalize()+" line · %d/5 gates" % junction_index)
		elif not junction_failure.is_empty():
			result+="  ·  "+junction_failure
	elif not transfer_starts.is_empty():
		if start_time>=0:
			result+="  ·  Transfers %d/%d" % [transfer_index,transfer_starts.size()]
		elif not transfer_failure.is_empty():
			result+="  ·  "+transfer_failure
	if not race_best.is_empty():
		result+="  ·  PB %.2fs" % float(race_best.time)
		if race_new_best:
			result+="  ·  NEW PB!"
		elif not race_splits.is_empty():
			result+="  ·  Split %+.2fs" % race_split_delta
	hud.text = "%s  ·  Route seed %s  ·  %s\n%.1f km/h  |  WASD move · Mouse look · Space jump · R reset spawn\n1–9 / 0 course starts · [ / ] previous / next route · Esc map" % [data.routes[lane].display_name(),str(data.routes[lane].course_seed) if data.routes[lane].course_seed > 0 else "legacy",result,penguin.velocity.length()*3.6]

func _reset_race_record() -> void:
	race_record_key=""
	race_best={}
	race_samples.clear()
	race_splits.clear()
	race_peak_speed=0.0
	race_sample_clock=0.0
	race_attempt_active=false
	race_new_best=false
	race_split_delta=0.0
	if not summit_descent and not data.routes[lane].is_junction():
		_select_race_record("main")

func _select_race_record(path_id: String) -> void:
	var revision:=data.route_geometry_revision(lane)
	if data.routes[lane].is_junction():
		revision=junction_graph.race_revision(path_id)
	race_record_key=PeakRaceRecords.key(data.routes[lane].course_id,path_id,revision)
	race_best=PeakRaceRecords.load_record(race_record_directory,race_record_key)
	if not race_splits.is_empty() and not race_best.is_empty():
		race_split_delta=race_splits.back()-float(race_best.splits[race_splits.size()-1])

func _capture_race(p: Vector3) -> void:
	if not race_attempt_active: return
	race_peak_speed=maxf(race_peak_speed,penguin.velocity.length())
	while race_samples.size()<PeakRaceRecords.MAX_SAMPLES and race_sample_clock+PeakRaceRecords.INTERVAL<=elapsed:
		race_sample_clock+=PeakRaceRecords.INTERVAL
		race_samples.append(p)
	var route:=data.routes[lane]
	while race_splits.size()<PeakRaceRecords.SPLIT_FRACTIONS.size():
		var gate:=lerpf(route.anchor.y+3.0,route.anchor.y+route.length_m()-4.0,PeakRaceRecords.SPLIT_FRACTIONS[race_splits.size()])
		if p.z<gate: break
		race_splits.append(elapsed)
		if not race_best.is_empty():
			race_split_delta=elapsed-float(race_best.splits[race_splits.size()-1])
	if not is_instance_valid(ghost): return
	# Fork replays begin only after choosing the matching path; no wrong-line ghost.
	var samples: PackedVector3Array=race_best.get("samples",PackedVector3Array())
	var frame:=elapsed/PeakRaceRecords.INTERVAL
	var index:=floori(frame)
	ghost.visible=index>=0 and index+1<samples.size()
	if ghost.visible:
		ghost.position=samples[index].lerp(samples[index+1],frame-float(index))+Vector3.UP*0.45

func _finish_race_record() -> void:
	if not race_attempt_active or race_record_key.is_empty(): return
	var record: Dictionary={"time":elapsed,"peak":race_peak_speed,"splits":race_splits.duplicate(),"samples":race_samples.duplicate()}
	race_new_best=PeakRaceRecords.save_if_better(race_record_directory,race_record_key,record)
	race_best=PeakRaceRecords.load_record(race_record_directory,race_record_key)

func _reset_junction() -> void:
	junction_path=""
	junction_index=0
	junction_failure=""
	junction_graph=PeakJunctionProfile.graph(data,lane) if data.routes[lane].is_junction() else null

func _validate_junction(route: PeakRoute,p: Vector3) -> void:
	var start := float(route.anchor.y)+12.0
	var gates := [start+PeakJunctionProfile.SHARED_GATE,start+PeakJunctionProfile.CHOICE_GATE,start+PeakJunctionProfile.BRANCH_GATE,start+PeakJunctionProfile.MERGE_GATE,float(route.anchor.y)+route.length_m()-4.0]
	if junction_index>=gates.size():
		return
	var z: float=gates[junction_index]
	if p.z<z:
		return
	if previous_z>=z:
		junction_failure="Missed junction gate · R retry"
		start_time=-1.0
		return
	var segment := ""
	var race := junction_path
	match junction_index:
		0:
			segment="shared"
			race="left" # Identical shared segment in both paths.
		1:
			var side := -1.0 if p.x<route.anchor.x else 1.0
			race="left" if side<0 else "right"
			if absf(p.x-data.route_point(lane,z,side*PeakJunctionProfile.BRANCH_U).x)>PeakJunctionProfile.GATE_RADIUS:
				junction_failure="Missed branch gate · R retry"
				start_time=-1.0
				return
			junction_path=race
			_select_race_record(race)
			segment=race
		2:
			var side := -1.0 if race=="left" else 1.0
			if absf(p.x-data.route_point(lane,z,side*PeakJunctionProfile.BRANCH_U).x)>PeakJunctionProfile.GATE_RADIUS:
				junction_failure="Wrong branch gate · R retry"
				start_time=-1.0
				return
			segment=race+"_exit"
		3:
			segment=race+"_merge"
		4:
			segment="finish"
	var advanced := junction_graph.advance(race,junction_index,segment)
	if advanced<0:
		start_time=-1.0
		junction_failure="Invalid junction path · R retry"
	else:
		junction_index=advanced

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

func _validate_transfer(p: Vector3) -> void:
	if transfer_index>=transfer_starts.size():
		return
	var launch := transfer_starts[transfer_index]+ParametricCourseModule.GAP_START
	var catch := transfer_starts[transfer_index]+ParametricCourseModule.GAP_END
	var lip_y := data.route_point(lane,launch,0.0).y
	if p.z<=launch:
		transfer_air_seen=false
	if p.z>launch+0.6 and p.z<catch-0.6:
		if p.y<lip_y-3.0 or penguin.grounded:
			transfer_failure="Missed transfer %d · R retry" % (transfer_index+1)
			start_time=-1.0
		else:
			transfer_air_seen=true
	if previous_z<catch and p.z>=catch:
		if not transfer_air_seen or p.y<lip_y-3.0:
			transfer_failure="Missed transfer %d · R retry" % (transfer_index+1)
			start_time=-1.0
		else:
			transfer_index+=1
			transfer_air_seen=false
			transfer_crossed=transfer_index==transfer_starts.size()

func _inside_route(index: int,point: Vector3) -> bool:
	if point.z<data.routes[index].anchor.y or point.z>data.routes[index].anchor.y+data.routes[index].length_m()+1.0:
		return false
	return point.x>=data.route_point(index,point.z,-1).x-0.8 and point.x<=data.route_point(index,point.z,1).x+0.8

func _load_descent_record(path: String = DESCENT_RECORD_PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path)!=OK:
		return
	var time = config.get_value("descent","time",INF)
	var splits = config.get_value("descent","splits",[])
	if not (time is float or time is int) or not is_finite(float(time)) or float(time)<=0.0:
		return
	if not splits is Array or splits.size()!=DESCENT_SPLIT_FRACTIONS.size():
		return
	var validated: Array[float] = []
	var last := 0.0
	for value in splits:
		if not (value is float or value is int) or not is_finite(float(value)) or float(value)<=last or float(value)>=float(time):
			return
		last=float(value)
		validated.append(last)
	descent_best=float(time)
	descent_best_splits.assign(validated)
	var samples = config.get_value("descent","ghost",PackedVector3Array())
	if samples is PackedVector3Array and samples.size()>1 and samples.size()<GHOST_MAX_SAMPLES and absf(float(samples.size()-1)*GHOST_INTERVAL-descent_best)<0.25:
		for sample in samples:
			if not sample.is_finite():
				return
		ghost_best_samples.assign(Array(samples))

func _save_descent_record(path: String = DESCENT_RECORD_PATH) -> void:
	var config := ConfigFile.new()
	config.set_value("descent","time",descent_best)
	config.set_value("descent","splits",descent_best_splits)
	config.set_value("descent","ghost",PackedVector3Array(ghost_best_samples))
	if config.save(path)!=OK:
		push_warning("Could not save Great Descent personal best")

func _create_descent_ghost() -> void:
	ghost=MeshInstance3D.new()
	var shape := CapsuleMesh.new()
	shape.radius=0.32
	shape.height=0.9
	ghost.mesh=shape
	var material := StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color=Color(0.35,0.85,1.0,0.38)
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.material_override=material
	ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	ghost.visible=false

func _update_descent_ghost(p: Vector3) -> void:
	while ghost_samples.size()<GHOST_MAX_SAMPLES and ghost_sample_clock+GHOST_INTERVAL<=descent_elapsed:
		ghost_sample_clock+=GHOST_INTERVAL
		ghost_samples.append(p)
	if not is_instance_valid(ghost):
		return
	var frame := descent_elapsed/GHOST_INTERVAL
	var index := floori(frame)
	ghost.visible=index>=0 and index+1<ghost_best_samples.size()
	if ghost.visible:
		ghost.position=ghost_best_samples[index].lerp(ghost_best_samples[index+1],frame-float(index))+Vector3.UP*0.45

static func descent_medal(seconds: float) -> String:
	if not is_finite(seconds) or seconds<=0.0:
		return "UNRANKED"
	if seconds<=DESCENT_GOLD_SECONDS:
		return "GOLD"
	if seconds<=DESCENT_SILVER_SECONDS:
		return "SILVER"
	if seconds<=DESCENT_BRONZE_SECONDS:
		return "BRONZE"
	return "FINISHER"

func _update_freestyle(delta: float) -> void:
	if penguin.grounded:
		freestyle_armed=true
		return
	if not freestyle_armed:
		return
	if not freestyle_airborne:
		freestyle_airborne=true
		freestyle_airtime=0.0
		freestyle_peak_speed=0.0
	freestyle_airtime+=delta
	freestyle_peak_speed=maxf(freestyle_peak_speed,penguin.velocity.length())

func _freestyle_wall_hit(_normal: Vector3) -> void:
	_clear_tricks()
	freestyle_combo=0
	freestyle_airborne=false
	freestyle_armed=false
	freestyle_airtime=0.0
	freestyle_peak_speed=0.0

func _freestyle_landing(quality: float) -> void:
	if not summit_descent or river_reached or not freestyle_airborne:
		return
	freestyle_airborne=false
	var trick_bonus := trick_pending + maxi(0,trick_types.size()-1)*100
	var incomplete := trick_axis!=Vector3.ZERO
	_clear_tricks()
	if incomplete:
		freestyle_combo=0
		freestyle_last_award=0
		return
	if freestyle_airtime<0.45 or freestyle_peak_speed<8.0:
		return
	if quality<0.8:
		freestyle_combo=0
		freestyle_last_award=0
		return
	freestyle_combo=mini(freestyle_combo+1,5)
	freestyle_last_award=(roundi(minf(freestyle_airtime,5.0)*100.0*quality)+trick_bonus)*freestyle_combo
	freestyle_score+=freestyle_last_award

func _start_trick(key: int) -> void:
	if not freestyle_airborne or penguin.grounded or trick_axis!=Vector3.ZERO or trick_pending>=900:
		return
	trick_axis=Vector3.UP if key==KEY_Q else (-Vector3.UP if key==KEY_E else (Vector3.RIGHT if key==KEY_T else Vector3.FORWARD))
	trick_progress=0.0
	trick_name="BACKFLIP" if key==KEY_T else ("BARREL ROLL" if key==KEY_Y else "360 SPIN")

func _update_trick(delta: float) -> void:
	if trick_axis==Vector3.ZERO:
		return
	trick_progress=minf(1.0,trick_progress+delta/TRICK_DURATION)
	if is_instance_valid(trick_visual):
		trick_visual.basis=Basis(trick_axis,TAU*trick_progress)
	if trick_progress>=1.0:
		trick_pending+=300 if trick_axis==Vector3.RIGHT else (250 if trick_axis==Vector3.FORWARD else 200)
		if not trick_types.has(trick_name):
			trick_types.append(trick_name)
		trick_axis=Vector3.ZERO
		if is_instance_valid(trick_visual):
			trick_visual.basis=Basis.IDENTITY

func _clear_tricks() -> void:
	trick_axis=Vector3.ZERO
	trick_progress=0.0
	trick_pending=0
	trick_types.clear()
	trick_name=""
	if is_instance_valid(trick_visual):
		trick_visual.basis=Basis.IDENTITY

func _load_freestyle_record() -> void:
	var config := ConfigFile.new()
	if config.load(FREESTYLE_RECORD_PATH)==OK:
		var value = config.get_value("freestyle","best",0)
		if value is int and value>=0:
			freestyle_best=value

func _save_freestyle_record() -> void:
	var config := ConfigFile.new()
	config.set_value("freestyle","best",freestyle_best)
	if config.save(FREESTYLE_RECORD_PATH)!=OK:
		push_warning("Could not save freestyle record")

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

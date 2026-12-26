extends SceneTree

var failures := 0
func _initialize() -> void: call_deferred("_run")
func check(label: String,ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1

func _run() -> void:
	var base := PeakWorldDefinition.generate(2412).with_showcase()
	check("signature line registration is available",base.has_method("with_frozen_waves"))
	if not base.has_method("with_frozen_waves"):
		print("FROZEN WAVES failures=",failures)
		quit(1)
		return
	var world := base.call("with_frozen_waves") as PeakWorldDefinition
	check("new signature line preserves existing world and course registry",world!=null and world.routes.size()==base.routes.size()+1 and world.validate().is_empty())
	if world==null:
		quit(1)
		return
	var route := world.routes.back() as PeakRoute
	check("signature course is visible by its own name",route.display_name()=="Frozen Waves")
	check("signature cannot be regenerated or overlapped",world.regenerate_route(world.routes.size()-1,12345)==null and world.create_course(12345,Vector2(route.anchor))==null)
	check("known river seed that finished below reset boundary is rejected",base.create_course(1109202621,Vector2(-4400,2188))==null)
	var occupied := base.create_course(777123,Vector2(FrozenWavesProfile.ANCHOR))
	check("existing custom course wins over default authored installation",occupied!=null and occupied.with_frozen_waves()==null)
	var saved := "user://frozen_waves_test.tres"
	var written := world.save_world(saved)==OK
	var loaded := PeakWorldDefinition.load_world(saved)
	check("authored line persists unchanged through save and load",written and loaded!=null and loaded.fingerprint()==world.fingerprint())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved))
	var old := base.copy_world()
	old.version=2
	var migration_path := "user://frozen_waves_migration_test.tres"
	var old_written := ResourceSaver.save(old,migration_path)==OK
	var migrated := PeakWorldDefinition.load_world(migration_path)
	check("explicit V2 four-route world migrates without losing anchors or routes",old_written and migrated!=null and migrated.fingerprint()==base.fingerprint())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(migration_path))
	PeakWorldDefinition.working=world.copy_world()
	PeakWorldDefinition.play_route=world.routes.size()-1
	PeakWorldDefinition.summit_descent=false
	PeakWorldDefinition.roam_spawn=Vector3.INF
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	if play==null:
		check("signature line loads in the canonical world",false)
		quit(1)
		return
	for i in range(60): await physics_frame
	check("actual penguin spawns grounded at signature start",play.penguin.grounded and play.penguin.position.distance_to(world.route_point(play.lane,route.anchor.y,0))<1.5)
	print("MESH chunks=",play.world.chunk_count," triangles=",play.world.triangle_count," build_ms=",play.world.build_ms)
	check("bounded entire terrain including the new line",play.world.chunk_count<=200 and play.world.triangle_count<650000)
	var space := play.get_world_3d().direct_space_state
	for idx in range(FrozenWavesProfile.GAPS.size()):
		var launch := FrozenWavesProfile.gap_launch_z(idx)
		var catch := FrozenWavesProfile.gap_catch_z(idx)
		var p := world.route_point(play.lane,(launch+catch)*0.5,0.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,3000,p.z),Vector3(p.x,-100,p.z),2))
		check("real recessed gap %d, no invisible launch-height collider"%(idx+1),not hit.is_empty() and world.route_point(play.lane,launch,0).y-hit.position.y>10.0)
	var frames := 0
	var surf := 0
	var air := 0
	var peak := 0.0
	var steering := 0
	var max_error := 0.0
	var timed := false
	Input.action_press("move_forward")
	for tick in range(18000):
		var pos := play.penguin.position
		var t := pos.z-route.anchor.y
		var desired_x := FrozenWavesProfile.center_x(t+6.0)
		for gate in FrozenWavesProfile.BANK_GATES:
			var relative: float=t-float(gate[0])
			desired_x+=float(gate[1])*smoothstep(-170.0,-28.0,relative)*(1.0-smoothstep(18.0,170.0,relative))
		var error := desired_x-pos.x-play.penguin.velocity.x*1.1
		if error>2.5:
			Input.action_press("move_left")
			Input.action_release("move_right")
			steering+=1
		elif error< -2.5:
			Input.action_press("move_right")
			Input.action_release("move_left")
			steering+=1
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await physics_frame
		frames+=1
		surf+=int(play.penguin.movement_state==SurfMovementController.MovementState.SURF)
		air+=int(not play.penguin.grounded)
		peak=maxf(peak,play.penguin.velocity.length())
		max_error=maxf(max_error,absf(pos.x-FrozenWavesProfile.center_x(t)))
		timed=timed or play.start_time>=0
		if tick%600==0:
			print("WAVE tick=",tick," p=",play.penguin.position," v=",play.penguin.velocity," state=",play.penguin.movement_state," timer=",play.start_time," gaps=",play.wave_gap_index," banks=",play.wave_bank_index," missed=",play.wave_failure)
		if play.finished or play.reset_count>0 or (timed and play.start_time<0):
			break
	for action in ["move_forward","move_left","move_right"]: Input.action_release(action)
	print("WAVE RUN finish=",play.finished," time=",play.elapsed," gaps=",play.wave_gap_index," banks=",play.wave_bank_index," missed=",play.wave_failure," resets=",play.reset_count," surf_s=",float(surf)/60.0," air_s=",float(air)/60.0," frames=",frames," peak=",peak," steering_frames=",steering," max_error=",max_error," end=",play.penguin.position)
	check("real steered run finishes both bank gates and mandatory jumps",play.finished and play.wave_gap_index==2 and play.wave_bank_index==2 and play.reset_count==0)
	check("line has meaningful surf and air time",float(surf)/float(frames)>0.12 and air>=360 and steering>120)
	check("signature run is a 90–180 second challenge",play.elapsed>=90.0 and play.elapsed<=180.0)
	check("finish ties into the frozen river",PeakRangeTerrain.river_reached(play.penguin.position) and play.penguin.grounded)
	# Negative diagnostic only after real completion: falling into the
	# recessed floor may allow recovery but must invalidate a race time.
	play._reset(play.lane)
	play.start_time=0.0
	var gap_mid := FrozenWavesProfile.gap_launch_z(0)+FrozenWavesProfile.GAP_WIDTH*0.5
	var gully := world.route_point(play.lane,gap_mid,0.0)
	play.previous_z=gap_mid-1.0
	play.penguin.position=gully+Vector3.UP*0.75
	play.penguin.reset_movement()
	await physics_frame
	await physics_frame
	check("falling into gap cannot count as a successful transfer",play.start_time<0 and not play.finished and play.wave_gap_index==0)
	play._reset(play.lane)
	check("restart restores signature start and clears transfers",play.penguin.position.distance_to(world.route_point(play.lane,route.anchor.y,0.0))<1.5 and play.wave_gap_index==0 and play.wave_bank_index==0 and not play.finished)
	var forward_timed := false
	Input.action_press("move_forward")
	for i in range(5000):
		await physics_frame
		forward_timed=forward_timed or play.start_time>=0.0
		if forward_timed and play.start_time<0.0: break
		if play.finished or play.reset_count>0: break
	Input.action_release("move_forward")
	print("FORWARD ONLY bank_count=",play.wave_bank_index," finish=",play.finished," reason=",play.wave_failure)
	check("holding W alone misses a timed bank gate",forward_timed and play.start_time<0.0 and play.wave_failure.begins_with("Missed bank") and not play.finished)
	print("FROZEN WAVES failures=",failures)
	quit(failures)

extends SceneTree
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(label: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1

func _run() -> void:
	PeakWorldPlaytest.race_record_directory="user://qa_transfer_records_"+str(Time.get_ticks_usec())
	# Exercise the installed fresh-world route, not a test-only profile.
	PeakWorldDefinition.working=null
	var world := PeakWorldDefinition.current_world()
	var lane := -1
	for i in range(world.routes.size()):
		if world.routes[i].course_id=="twin-glacier": lane=i
	if lane<0:
		check("Twin Glacier installed",false)
		quit(1)
		return
	var route: PeakRoute = world.routes[lane]
	check("Twin Glacier installed in default document",route.course_id=="twin-glacier" and route.anchor==Vector2i(196,180))
	var error := world.validate()
	check("two transfers connected by fixed glides validate: "+error,error.is_empty())
	if not error.is_empty():
		quit(1)
		return
	var starts := route.transfer_starts()
	check("two distinct world-space offsets",starts==PackedFloat32Array([216,322]))
	var edited := world.copy_world()
	edited.routes[lane].modules[2].length_m+=1
	check("unsafe edited connector rejected",not edited.validate().is_empty())
	edited=world.copy_world()
	edited.routes[lane].modules.remove_at(2)
	check("adjacent transfers rejected",not edited.validate().is_empty())
	edited=world.copy_world()
	edited.routes[lane].anchor=Vector2i(4000,roundi(PeakRangeTerrain.river_z(4000)))
	check("low valley composite rejected",not edited.validate().is_empty())
	var path := "user://qa_composite_transfer.tres"
	check("composite saves",world.save_world(path)==OK)
	var loaded := PeakWorldDefinition.load_world(path)
	check("composite exact save/load",loaded!=null and loaded.fingerprint()==world.fingerprint())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	PeakWorldDefinition.working=null
	PeakWorldDefinition.play_route=lane-1
	PeakWorldDefinition.summit_descent=false
	PeakWorldDefinition.roam_spawn=Vector3.INF
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	if play==null:
		check("mountain launches",false)
		quit(1)
		return
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_BRACKETRIGHT
	play._input(key)
	check("next-route action reaches route beyond number keys",play.lane==lane)
	for i in range(world.routes.size()-lane): play._input(key)
	check("next-route wraps to first registered route",play.lane==0)
	key.keycode=KEY_BRACKETLEFT
	for i in range(world.routes.size()-lane): play._input(key)
	for i in range(60): await physics_frame
	check("actual default route launches grounded",play.lane==lane and play.penguin.grounded and play.data.fingerprint()==world.fingerprint())
	print("COMPOSITE MESH chunks=",play.world.chunk_count," triangles=",play.world.triangle_count," build_ms=",play.world.build_ms)
	check("world remains within mesh budget",play.world.chunk_count<=200 and play.world.triangle_count<650000)
	var space := play.get_world_3d().direct_space_state
	for start in starts:
		var launch := world.route_point(lane,start+ParametricCourseModule.GAP_START,0)
		var floor := world.route_point(lane,start+(ParametricCourseModule.GAP_START+ParametricCourseModule.GAP_END)*0.5,0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(floor+Vector3.UP*30,floor-Vector3.UP*2,2))
		check("actual ravine collision below launch at "+str(start),not hit.is_empty() and launch.y-hit.position.y>10)
		for seam in [start,start+ParametricCourseModule.TRANSFER_LENGTH]:
			var max_error := 0.0
			var missing := 0
			for z in [seam-1.0,seam,seam+1.0]:
				for u in [-0.8,-0.4,0.0,0.4,0.8]:
					var point := world.route_point(lane,z,u)
					hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,2))
					if hit.is_empty(): missing+=1
					else: max_error=maxf(max_error,absf(hit.position.y-point.y))
			check("seam collision at %s: error %s"%[seam,max_error],missing==0 and max_error<0.15)
	var peak := 0.0
	var air := [0,0]
	var camera_ok := true
	var resets := play.reset_count
	Input.action_press("move_forward")
	for tick in range(3600):
		var player := play.penguin
		var target := world.route_point(lane,player.position.z+3.0,0.0)
		var error_x := target.x-player.position.x-player.velocity.x*0.5
		if error_x>0.7:
			Input.action_press("move_left")
			Input.action_release("move_right")
		elif error_x< -0.7:
			Input.action_press("move_right")
			Input.action_release("move_left")
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await physics_frame
		var p := play.penguin.position
		peak=maxf(peak,play.penguin.velocity.length())
		camera_ok=camera_ok and play.camera.global_position.is_finite() and play.camera.camera.global_position.is_finite()
		for j in range(starts.size()):
			if p.z>starts[j]+ParametricCourseModule.GAP_START and p.z<starts[j]+ParametricCourseModule.GAP_END and not play.penguin.grounded:
				air[j]+=1
		if tick%300==0: print("TRACE ",tick," p=",p," v=",play.penguin.velocity," index=",play.transfer_index," timer=",play.start_time)
		if play.finished or play.reset_count!=resets or not play.transfer_failure.is_empty() or (play.elapsed>0 and play.start_time<0): break
	Input.action_release("move_forward")
	Input.action_release("move_left")
	Input.action_release("move_right")
	print("COMPOSITE time=",play.elapsed," peak=",peak," air=",air," transfers=",play.transfer_index," finished=",play.finished," resets=",play.reset_count-resets," failure=",play.transfer_failure)
	check("actual two-gap route finishes",play.finished and play.transfer_index==2 and play.transfer_crossed and play.reset_count==resets and camera_ok and air[0]>=10 and air[1]>=10)
	var record_key:=play.race_record_key
	var best:=PeakRaceRecords.load_record(PeakWorldPlaytest.race_record_directory,record_key)
	check("valid transfer finish writes local PB",play.race_new_best and not best.is_empty() and absf(float(best.time)-play.elapsed)<0.001)
	# Diagnostic state setup (not a playtest): failed second gap may not reuse
	# first gap's airborne flag or receive a valid finish.
	play._reset(lane)
	play.start_time=0
	play.transfer_index=1
	var second_floor := world.route_point(lane,starts[1]+45.0,0)
	play.previous_z=second_floor.z-1
	play.penguin.position=second_floor+Vector3.UP
	play.penguin.reset_movement()
	await physics_frame
	await physics_frame
	check("falling into second gap invalidates run",play.start_time<0 and not play.finished and play.transfer_index==1)
	play._reset(lane)
	play.start_time=0
	play.transfer_index=1
	var finish := world.route_point(lane,route.anchor.y+route.length_m()-3.0,0)
	play.previous_z=finish.z-1
	play.penguin.position=finish+Vector3.UP
	play.penguin.reset_movement()
	await physics_frame
	await physics_frame
	check("skipping last gap cannot finish",not play.finished and play.start_time<0)
	play._reset(lane)
	check("restart clears both gap checkpoints",play.transfer_index==0 and not play.transfer_air_seen and not play.transfer_crossed and play.transfer_failure.is_empty())
	check("invalid transfer attempts preserve original PB",PeakRaceRecords.load_record(PeakWorldPlaytest.race_record_directory,record_key)==best)
	DirAccess.remove_absolute(PeakRaceRecords.filename(PeakWorldPlaytest.race_record_directory,record_key))
	DirAccess.remove_absolute(PeakWorldPlaytest.race_record_directory)
	PeakWorldPlaytest.race_record_directory=PeakRaceRecords.DEFAULT_DIRECTORY
	check("audio drains",await FeedbackAudioLifetime.shutdown(self))
	print("COMPOSITE TRANSFER failures=",failures)
	quit(failures)

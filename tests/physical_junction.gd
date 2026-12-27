extends SceneTree
var failures:=0
var observed_ghost:=false
func _initialize()->void:
	call_deferred("_run")
func check(label:String,ok:bool)->void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1

func _run()->void:
	PeakWorldPlaytest.race_record_directory="user://qa_fork_records_"+str(Time.get_ticks_usec())
	PeakWorldDefinition.working=null
	var data:=PeakWorldDefinition.current_world()
	var lane:=-1
	for i in range(data.routes.size()):
		if data.routes[i].course_id=="forked-glacier": lane=i
	check("Forked Glacier registered on fresh mountain",lane>=0)
	if lane<0:
		quit(1)
		return
	var reverse_sculpt := "sculpt_reverse" in OS.get_cmdline_user_args()
	var sculpted := "sculpt" in OS.get_cmdline_user_args() or reverse_sculpt
	if reverse_sculpt:
		data=data.sculpt_junction(lane,Vector3(-0.5,0.5,-0.5))
	elif sculpted:
		# Exercise the native editor, its undo history and runtime handoff.
		PeakWorldDefinition.working=data.copy_world()
		PeakWorldDefinition.play_route=lane
		PeakWorldDefinition.explore_map_only=false
		change_scene_to_file("res://scenes/maps/peak_builder/editor.tscn")
		await process_frame
		await process_frame
		var editor:=current_scene as PeakBuilderEditor
		if editor==null:
			check("editor launches",false)
			quit(1)
			return
		check("fork sculpt inspector visible",editor.junction_inspector.visible and not editor.module_inspector.visible)
		var original:=editor.data.fingerprint()
		editor.junction_fields[0].value=0.5
		editor.junction_fields[1].value=-0.5
		editor.junction_fields[2].value=0.5
		editor._apply_junction()
		var changed:=editor.data.fingerprint()
		check("editor applies bounded physical edit",changed!=original and editor.data.routes[lane].junction_sculpt==Vector3(0.5,-0.5,0.5))
		check("edited preview rebuilds only affected region",editor.mountain.reused_detail_regions==editor.mountain.detail_regions.size()-1)
		editor._replace()
		check("protected fork cannot be replaced",editor.data.fingerprint()==changed)
		editor._undo()
		check("undo restores original geometry",editor.data.fingerprint()==original)
		editor._redo()
		check("redo restores edit",editor.data.fingerprint()==changed)
		data=editor.data.copy_world()
	var route:=data.routes[lane]
	var start:=float(route.anchor.y)+12.0
	var graph:=PeakJunctionProfile.graph(data,lane)
	check("two paths share one approach and one exit",graph.users_of("shared").size()==2 and graph.users_of("finish").size()==2 and graph.segments.size()==8 and not graph.remove_segment("shared"))
	var edited:=data.copy_world()
	edited.routes[lane].modules[0].length_m+=1
	check("unproven changes to shared geometry rejected",not edited.validate().is_empty())
	var path:="user://qa_fork.tres"
	check("fork saves",data.save_world(path)==OK)
	var loaded:=PeakWorldDefinition.load_world(path)
	check("fork exact save and reload",loaded!=null and loaded.fingerprint()==data.fingerprint())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	PeakWorldDefinition.working=data.copy_world() if sculpted else null
	PeakWorldDefinition.play_route=lane
	PeakWorldDefinition.summit_descent=false
	PeakWorldDefinition.roam_spawn=Vector3.INF
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play:=current_scene as PeakWorldPlaytest
	if play==null:
		check("mountain launches",false)
		quit(1)
		return
	for i in range(60): await physics_frame
	check("actual fork selected and grounded",play.lane==lane and play.penguin.grounded and play.data.fingerprint()==data.fingerprint())
	print("JUNCTION MESH chunks=",play.world.chunk_count," triangles=",play.world.triangle_count," build_ms=",play.world.build_ms)
	check("mesh budget retained",play.world.chunk_count<=200 and play.world.triangle_count<650000)
	var space:=play.get_world_3d().direct_space_state
	var missing:=0
	var max_error:=0.0
	for z in [start-1.0,start,start+1.0,start+11.0,start+24.0,start+45.0,start+60.0,start+75.0,start+100.0,start+112.0,start+113.0]:
		for u in [-1.0,-0.8,-0.5,-0.2,0.0,0.2,0.5,0.8,1.0]:
			var p:=data.route_point(lane,z,u)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*2,2))
			if hit.is_empty(): missing+=1
			else: max_error=maxf(max_error,absf(hit.position.y-p.y))
	print("JUNCTION collision missing=",missing," max_error=",max_error)
	check("split, both banks, and merge collision match surface",missing==0 and max_error<0.15)
	# Both races reference exactly one terrain collider at shared start and
	# exit interior locations, not two overlapping course meshes.
	var unique_shared:=true
	for z in [route.anchor.y+5.25,route.anchor.y+route.length_m()-5.25]:
		var point:=data.route_point(lane,z,0.0)
		var query:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,2)
		var hit:=space.intersect_ray(query)
		if hit.is_empty():
			unique_shared=false
		else:
			query.exclude=[hit.rid]
			unique_shared=unique_shared and space.intersect_ray(query).is_empty()
	check("one collider per shared approach and exit",unique_shared)
	var middle:=data.route_point(lane,start+56.0,0.0)
	var left:=data.route_point(lane,start+56.0,-0.5)
	var right:=data.route_point(lane,start+56.0,0.5)
	check("physical snow spine separates two channels",middle.y-left.y>(4.5 if sculpted else 5.0) and middle.y-right.y>(4.5 if sculpted else 5.0) and right.x-left.x>12.0)
	var keys:Array[String]=[]
	for side in [-1.0,1.0]:
		await ride(play,data,lane,side)
		var key:=play.race_record_key
		keys.append(key)
		var record:=PeakRaceRecords.load_record(PeakWorldPlaytest.race_record_directory,key)
		check("actual valid branch persists PB and replay",play.race_new_best and not record.is_empty() and absf(float(record.time)-play.elapsed)<0.001 and record.samples.size()>10)
	check("left and right PB records independent",keys[0]!=keys[1])
	var prior_left:=PeakRaceRecords.load_record(PeakWorldPlaytest.race_record_directory,keys[0])
	observed_ghost=false
	await ride(play,data,lane,-1.0)
	check("repeat left ride displays matching local ghost",observed_ghost and play.race_record_key==keys[0] and float(play.race_best.time)<=float(prior_left.time))
	# Real forward-only attempt: the divide must not be a valid shortcut.
	play._reset(lane)
	for i in range(60): await physics_frame
	Input.action_press("move_forward")
	for tick in range(1800):
		await physics_frame
		if play.finished or (play.elapsed>0 and play.start_time<0): break
	Input.action_release("move_forward")
	print("FORK CENTER time=",play.elapsed," index=",play.junction_index," finished=",play.finished," failure=",play.junction_failure)
	check("center spine cannot bypass branch checkpoint",not play.finished and play.junction_index<5)
	# Diagnostic invalid-path setup, not a traversal run.
	play._reset(lane)
	play.start_time=0.0
	play.junction_index=2
	play.junction_path="left"
	var wrong:=data.route_point(lane,start+PeakJunctionProfile.BRANCH_GATE+0.1,0.5)
	play.previous_z=wrong.z-1
	play.penguin.position=wrong+Vector3.UP
	play.penguin.reset_movement()
	await physics_frame
	await physics_frame
	check("switching to wrong branch cannot finish the selected path",play.start_time<0 and not play.finished and not play.junction_failure.is_empty())
	play._reset(lane)
	check("restart clears fork state",play.junction_index==0 and play.junction_path.is_empty() and not play.finished and not play.race_attempt_active and not play.ghost.visible)
	check("invalid attempts do not create or replace records",DirAccess.get_files_at(PeakWorldPlaytest.race_record_directory).size()==2 and PeakRaceRecords.load_record(PeakWorldPlaytest.race_record_directory,keys[0]).time<=prior_left.time)
	for key in keys: DirAccess.remove_absolute(PeakRaceRecords.filename(PeakWorldPlaytest.race_record_directory,key))
	DirAccess.remove_absolute(PeakWorldPlaytest.race_record_directory)
	PeakWorldPlaytest.race_record_directory=PeakRaceRecords.DEFAULT_DIRECTORY
	check("audio drains",await FeedbackAudioLifetime.shutdown(self))
	print("PHYSICAL JUNCTION failures=",failures)
	quit(failures)

func ride(play:PeakWorldPlaytest,data:PeakWorldDefinition,lane:int,side:float)->void:
	var route:=data.routes[lane]
	var start:=float(route.anchor.y)+12.0
	play._reset(lane)
	for i in range(60): await physics_frame
	var resets:=play.reset_count
	var peak:=0.0
	var bank_frames:=0
	var camera_ok:=true
	Input.action_press("move_forward")
	for tick in range(3000):
		var player:=play.penguin
		var z:=player.position.z+3.0
		var local:=z-start
		# Gradually choose a channel before the ridge rises, then rejoin.
		var u:=side*0.5*smoothstep(0.0,32.0,local)*(1.0-smoothstep(80.0,108.0,local))
		var target:=data.route_point(lane,z,u)
		var error_x:=target.x-player.position.x-player.velocity.x*0.5
		if error_x>0.5:
			Input.action_press("move_left")
			Input.action_release("move_right")
		elif error_x< -0.5:
			Input.action_press("move_right")
			Input.action_release("move_left")
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await physics_frame
		peak=maxf(peak,player.velocity.length())
		camera_ok=camera_ok and play.camera.global_position.is_finite() and play.camera.camera.global_position.is_finite()
		if player.movement_state==SurfMovementController.MovementState.SURF: bank_frames+=1
		if play.ghost.visible: observed_ghost=true
		if tick%300==0: print("TRACE ",side," ",tick," p=",player.position," path=",play.junction_path," index=",play.junction_index," timer=",play.start_time)
		if play.finished or play.reset_count!=resets or (play.elapsed>0 and play.start_time<0): break
	Input.action_release("move_forward")
	Input.action_release("move_left")
	Input.action_release("move_right")
	print("FORK RUN side=",side," path=",play.junction_path," gates=",play.junction_index," time=",play.elapsed," peak=",peak," surf_frames=",bank_frames," resets=",play.reset_count-resets," finished=",play.finished," failure=",play.junction_failure)
	check("real input ride completes selected "+str(side)+" branch",play.finished and play.junction_path==("left" if side<0 else "right") and play.junction_index==5 and camera_ok and play.reset_count==resets and bank_frames>=10)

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
	check("ice cathedral is an independent collidable roof",play.world.has_node("IceCathedral") and play.world.get_node("IceCathedral").has_node("CollisionShape3D"))
	check("crest curl is an independent collidable ice wave",play.world.has_node("CrestCurl") and play.world.get_node("CrestCurl").has_node("CollisionShape3D"))
	var arch_z := float(FrozenWavesProfile.ANCHOR.y)+(FrozenWavesFormations.ARCH_START+FrozenWavesFormations.ARCH_END)*0.5+0.31
	var arch_floor := FrozenWavesProfile.point(arch_z,0.0)
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(arch_floor+Vector3.UP*4,arch_floor-Vector3.UP*4,2))
	var ceiling_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(arch_floor+Vector3.UP*4,arch_floor+Vector3.UP*100,2))
	var roof_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(arch_floor+Vector3.UP*100,arch_floor+Vector3.UP*4,2))
	check("cathedral preserves the original open rideable floor",not floor_hit.is_empty() and absf(floor_hit.position.y-arch_floor.y)<0.2 and floor_hit.collider.name.begins_with("Terrain"))
	check("cathedral overhang has real underside and solid top",not ceiling_hit.is_empty() and not roof_hit.is_empty() and ceiling_hit.collider.name=="IceCathedral" and roof_hit.collider.name=="IceCathedral" and ceiling_hit.position.y>arch_floor.y+14.0 and roof_hit.position.y>ceiling_hit.position.y+2.0)
	var curl_z := float(FrozenWavesProfile.ANCHOR.y)+(FrozenWavesFormations.CURL_START+FrozenWavesFormations.CURL_END)*0.5+0.31
	var curl_base := FrozenWavesFormations.shoulder_point(curl_z,1.0,2.0/3.0)
	var lip := curl_base+Vector3(-1.3,4.0,0.0)
	var curl_under := space.intersect_ray(PhysicsRayQueryParameters3D.create(lip,lip+Vector3.UP*40.0,2))
	var curl_top := space.intersect_ray(PhysicsRayQueryParameters3D.create(lip+Vector3.UP*40.0,lip,2))
	check("curl genuinely bends over the shoulder",not curl_under.is_empty() and not curl_top.is_empty() and curl_under.collider.name=="CrestCurl" and curl_top.collider.name=="CrestCurl" and curl_under.position.y>lip.y+5.0 and curl_top.position.y>curl_under.position.y+0.5)
	var face_probe := curl_base+Vector3(6.7,6.0,0.0)
	var curl_face := space.intersect_ray(PhysicsRayQueryParameters3D.create(face_probe,face_probe-Vector3.UP*5.8,2))
	check("curl lower riding face is exposed above the terrain",not curl_face.is_empty() and curl_face.collider.name=="CrestCurl" and curl_face.normal.y>0.4 and curl_face.normal.y<0.85)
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
	# Use the same geographic spawn as the Mountain Map's Crest freeride
	# entry. No velocity or position injection after the actual route starts.
	play.roam_spawn=FrozenWavesFormations.shelf_spawn()
	play._reset(play.lane)
	for i in range(60): await physics_frame
	check("crest spawn is grounded on the shared shoulder mesh",play.penguin.grounded and play.penguin.position.distance_to(play.roam_spawn)<1.5)
	var crest_air := 0
	var crest_surf := 0
	var crest_peak := 0.0
	var curl_contacts := 0
	var crest_start := play.penguin.position.z
	var crest_target_z := float(FrozenWavesProfile.ANCHOR.y)+FrozenWavesFormations.SHELF_END-55.0
	var max_crest_error := 0.0
	Input.action_press("move_forward")
	for tick in range(5200):
		var pos := play.penguin.position
		var local_z := pos.z-FrozenWavesProfile.ANCHOR.y
		var bank_excursion := 13.0*smoothstep(2410.0,2480.0,local_z)*(1.0-smoothstep(2540.0,2620.0,local_z))
		var desired_x := FrozenWavesFormations.shelf_center(pos.z+5.0).x+bank_excursion
		var error := desired_x-pos.x-play.penguin.velocity.x*1.1
		if error>1.8:
			Input.action_press("move_left")
			Input.action_release("move_right")
		elif error< -1.8:
			Input.action_press("move_right")
			Input.action_release("move_left")
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await physics_frame
		crest_peak=maxf(crest_peak,play.penguin.velocity.length())
		crest_air+=int(not play.penguin.grounded)
		crest_surf+=int(play.penguin.movement_state==SurfMovementController.MovementState.SURF)
		for contact_index in range(play.penguin.get_slide_collision_count()):
			var contact := play.penguin.get_slide_collision(contact_index)
			if contact.get_collider().name=="CrestCurl":
				curl_contacts+=1
		max_crest_error=maxf(max_crest_error,absf(pos.x-FrozenWavesFormations.shelf_center(pos.z).x))
		if tick%600==0: print("CREST tick=",tick," pos=",play.penguin.position," speed=",play.penguin.velocity.length()," error=",error)
		if play.penguin.position.z>=crest_target_z or play.reset_count>0: break
	for action in ["move_forward","move_left","move_right"]: Input.action_release(action)
	print("CREST RUN distance=",play.penguin.position.z-crest_start," max_error=",max_crest_error," surf=",crest_surf," air=",crest_air," peak=",crest_peak," grounded=",play.penguin.grounded," curl_contacts=",curl_contacts)
	check("actual freeride controller traverses the shelf alongside the timed lane",play.penguin.position.z>=crest_target_z and play.reset_count==0 and max_crest_error<18.0 and play.start_time<0 and crest_peak>8.0 and crest_surf>=60)
	# Leave the optional shoulder and continue downhill to the common river.
	# Crossing the finished race corridor partway down must not begin a race.
	var exit_z := play.penguin.position.z
	Input.action_press("move_forward")
	for tick in range(5000):
		var pos := play.penguin.position
		var desired_x := lerpf(FrozenWavesFormations.shelf_center(pos.z+5.0).x,FrozenWavesProfile.center_x(pos.z-FrozenWavesProfile.ANCHOR.y+6.0),smoothstep(exit_z,exit_z+220.0,pos.z))
		var error := desired_x-pos.x-play.penguin.velocity.x*1.1
		if error>2.5:
			Input.action_press("move_left")
			Input.action_release("move_right")
		elif error< -2.5:
			Input.action_press("move_right")
			Input.action_release("move_left")
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await physics_frame
		if tick%600==0: print("CREST EXIT tick=",tick," pos=",play.penguin.position," speed=",play.penguin.velocity.length())
		if (PeakRangeTerrain.river_reached(play.penguin.position) and play.penguin.grounded) or play.reset_count>0: break
	for action in ["move_forward","move_left","move_right"]: Input.action_release(action)
	check("crest smoothly rejoins the frozen river with real input and no race timer",PeakRangeTerrain.river_reached(play.penguin.position) and play.penguin.grounded and play.start_time<0 and play.reset_count==0)
	play._reset(play.lane)
	check("crest restart retains the geographic freeride spawn",play.penguin.position.distance_to(play.roam_spawn)<1.5 and play.start_time<0)
	# A second physical run starts on the exposed lower curl face, using
	# a collision point sampled from the same world mesh. It must move
	# downhill and actually contact the solid shell, not its heightfield.
	if not curl_face.is_empty() and curl_face.collider.name=="CrestCurl":
		play.roam_spawn=curl_face.position
		play._reset(play.lane)
		var curl_frames := 0
		var curl_surf := 0
		Input.action_press("move_forward")
		for i in range(240):
			await physics_frame
			for c in range(play.penguin.get_slide_collision_count()):
				if play.penguin.get_slide_collision(c).get_collider().name=="CrestCurl":
					curl_frames+=1
					if play.penguin.movement_state==SurfMovementController.MovementState.SURF:
						curl_surf+=1
			if play.reset_count>0: break
		Input.action_release("move_forward")
		print("CURL RIDE contacts=",curl_frames," surf_contacts=",curl_surf," distance=",play.penguin.position.z-curl_face.position.z," final=",play.penguin.position)
		check("real rider contacts and surfs the solid curled face",curl_frames>=5 and curl_surf>=3 and play.penguin.position.z>curl_face.position.z+5.0 and play.reset_count==0)
	else:
		check("real rider contacts and surfs the solid curled face",false)
	check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("FROZEN WAVES failures=",failures)
	quit(failures)

extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("_run")

func check(label: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var data := PeakWorldDefinition.generate(2412)
	check("mountain expands beyond prototype in both axes", PeakWorldDefinition.X_MAX - PeakWorldDefinition.X_MIN >= 500 and PeakWorldDefinition.Z_MAX - PeakWorldDefinition.Z_MIN >= 600)
	check("distinct high western and eastern peaks", data.terrain_height(-180, -48) > 125 and data.terrain_height(180, -35) > 125)
	check("lower glacial basin", data.terrain_height(0, 420) < 40)
	var showcase := data.with_showcase()
	check("new showcase appends a genuine transfer, protecting original routes",showcase != null and showcase.routes.size()==4 and showcase.routes[3].is_transfer() and data.routes.size()==3)
	if showcase == null:
		quit(1)
		return
	check("repeat registration cannot replace existing showcase",showcase.with_showcase()==null)
	var p := showcase.routes[3]
	var moved := data.create_transfer_course(642,Vector2(184,40))
	check("same module can be placed at another unused mountain pin",moved!=null and moved.routes[3].anchor==Vector2i(184,40))
	check("invalid or occupied pin cannot create transfer",data.create_transfer_course(642,Vector2(0,40))==null and data.create_transfer_course(642,Vector2(PeakWorldDefinition.X_MAX+1,40))==null)
	var saved := "user://alpine_transfer_test.tres"
	check("transfer route saves",showcase.save_world(saved)==OK)
	var loaded := PeakWorldDefinition.load_world(saved)
	check("transfer geometry and identity survive round trip",loaded!=null and loaded.fingerprint()==showcase.fingerprint() and loaded.routes[3].is_transfer())
	DirAccess.remove_absolute(saved)
	PeakWorldDefinition.working = showcase.copy_world()
	PeakWorldDefinition.play_route = 3
	PeakWorldDefinition.roam_spawn = Vector3.INF
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	if play == null:
		check("actual world loads",false)
		quit(1)
		return
	for i in range(60):
		await physics_frame
	check("actual player spawns grounded in same world",play.penguin.grounded and play.data.fingerprint()==showcase.fingerprint())
	print("MESH chunks=%d triangles=%d build_ms=%d" % [play.world.chunk_count,play.world.triangle_count,play.world.build_ms])
	check("bounded collision chunks",play.world.chunk_count>=10 and play.world.chunk_count<=200 and play.world.triangle_count<650000)
	var space := play.get_world_3d().direct_space_state
	var continuous := true
	for x in [-248.3,-180.3,-132.3,-60.3,1.3,130.3,180.3,248.3]:
		for z in [-127.3,-64.3,-28.3,0.3,63.3,64.3,127.3,191.3,319.3,320.3,383.3,510.3]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,300,z),Vector3(x,-20,z),2))
			continuous = continuous and not hit.is_empty()
	check("new outer terrain and chunk seams have matching collision",continuous)
	var launch := p.anchor.y+12.0+ParametricCourseModule.GAP_START
	var catch := p.anchor.y+12.0+ParametricCourseModule.GAP_END
	var lip := showcase.route_point(3,launch,0)
	var ravine := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(lip.x+0.1,300,(launch+catch)*0.5+0.1),Vector3(lip.x+0.1,-20,(launch+catch)*0.5+0.1),2))
	check("eight metre ravine has no surface at launch level",not ravine.is_empty() and lip.y-ravine.position.y>10.0)
	var saw_launch_surf := false
	var gap_ticks := 0
	var catch_surf := false
	var peak := 0.0
	var prior_z := play.penguin.position.z
	var reset_seen := false
	Input.action_press("move_forward")
	for tick in range(1500):
		await physics_frame
		var pos := play.penguin.position
		var state := play.penguin.movement_state
		peak = maxf(peak,play.penguin.velocity.length())
		if tick%120==0:
			print("TRACE %d pos=%s v=%s state=%s timer=%s" % [tick,pos,play.penguin.velocity,state,play.start_time])
		if pos.z<prior_z-5.0:
			reset_seen = true
			break
		prior_z = pos.z
		if pos.z<launch and state==SurfMovementController.MovementState.SURF:
			saw_launch_surf=true
		if pos.z>launch and pos.z<catch and not play.penguin.grounded and pos.y>lip.y-3:
			gap_ticks+=1
		if gap_ticks>0 and pos.z>=catch and state==SurfMovementController.MovementState.SURF:
			catch_surf=true
		if play.finished:
			break
	Input.action_release("move_forward")
	print("TRANSFER peak=%.2f m/s gap_ticks=%d time=%.2f reset=%s" % [peak,gap_ticks,play.elapsed,reset_seen])
	check("approach reaches genuine surf and gap is cleared in air",saw_launch_surf and gap_ticks>=10)
	check("second bank caught with actual surf state",catch_surf)
	check("mountain transfer finishes under real inputs and timer",play.finished and play.elapsed>0 and play.transfer_crossed and not reset_seen)
	# Diagnostic setup only after the actual run: a fallen player cannot gain
	# a valid time by crossing the gully underneath the airborne checkpoint.
	play._reset(3)
	play.start_time=0.0
	play.previous_z=launch+1.0
	play.penguin.position=Vector3(lip.x,ravine.position.y+0.75,(launch+catch)*0.5)
	play.penguin.reset_movement()
	await physics_frame
	await physics_frame
	check("falling into ravine invalidates timed attempt",play.start_time<0 and not play.finished)
	# At least one deterministic seed points outside the old prototype, with
	# exact coordinates repeatable across independent world documents.
	var outer_seed := false
	for seed in range(1,100):
		var anchor := PeakWorldDefinition.seed_anchor(seed)
		if absf(anchor.x)>PeakWorldDefinition.CORE_X or anchor.y>PeakWorldDefinition.CORE_Z_MAX or anchor.y<PeakWorldDefinition.CORE_Z_MIN:
			var candidate := data.create_course(seed)
			if candidate!=null and candidate.routes[3].anchor==anchor and data.create_course(seed).fingerprint()==candidate.fingerprint():
				outer_seed=true
				break
	check("deterministic seeds can register outer geographic courses",outer_seed)
	check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("ALPINE WORLD failures=", failures)
	quit(failures)

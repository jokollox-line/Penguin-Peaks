extends SceneTree
## Exercise the ten currently supported canonical mountain templates, not the
## legacy standalone Rookie Ridge strips. Each line uses one unmodified module.
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(label: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	var data := PeakWorldDefinition.generate(2412)
	data.routes.clear()
	# Pin the initial set; future extra variants need their own traversal
	# evidence and must not silently change the original test fixtures.
	var ids := ["gentle_glide","wide_meadow","left_sweep","right_sweep",
		"baby_halfpipe","deep_halfpipe","little_dip","blue_chute","easy_slalom_left","crossbank_right"]
	var templates: Array[ParametricCourseModule] = []
	for module in PeakWorldDefinition.templates():
		if module.id in ids:
			templates.append(module)
	for i in range(templates.size()):
		var route := PeakRoute.new()
		route.course_id = "qa-" + templates[i].id
		route.course_seed = 2412
		route.anchor = Vector2i(-200 + 44*i, 0)
		route.modules.append(templates[i])
		data.routes.append(route)
	# Two real neighbouring module junctions, in unused terrain beyond the
	# first ten fixtures. These exercise the same canonical mesh stitching.
	for pair in [["left_sweep","right_sweep"],["deep_halfpipe","blue_chute"]]:
		var route := PeakRoute.new()
		route.course_id = "qa-"+str(pair[0])+"-"+str(pair[1])
		route.course_seed = 2412
		route.anchor = Vector2i(-200+44*(data.routes.size()-templates.size()),124)
		for id in pair:
			for module in templates:
				if module.id == id:
					route.modules.append(module.duplicate() as ParametricCourseModule)
		data.routes.append(route)
	var validation := data.validate()
	check("ten single modules and two connected lines accepted by shared registry: " + validation, templates.size() == ids.size() and data.routes.size() == ids.size()+2 and validation.is_empty())
	if templates.size() != ids.size() or not validation.is_empty():
		quit(1)
		return
	PeakWorldDefinition.working = data
	PeakWorldDefinition.play_route = 0
	PeakWorldDefinition.summit_descent = false
	PeakWorldDefinition.roam_spawn = Vector3.INF
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	if play == null:
		check("actual shared mountain scene loaded", false)
		quit(1)
		return
	for lane in range(templates.size()):
		await check_single_module_collision(play,lane)
		await ride(play,lane,0.0)
		await ride(play,lane,0.8)
		await ride(play,lane,-0.8)
	for lane in range(templates.size(),play.data.routes.size()):
		play._reset(lane)
		await physics_frame
		var route := play.data.routes[lane]
		var junction := route.anchor.y+12.0+route.modules[0].length_m
		var collision_ok := true
		for z in [junction-1.0,junction,junction+1.0]:
			for u in [-0.8,-0.4,0.0,0.4,0.8]:
				var p := play.data.route_point(lane,z,u)
				var hit := play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*2,2))
				collision_ok = collision_ok and not hit.is_empty() and absf(hit.position.y-p.y)<0.15
		check(route.course_id+" actual inter-module junction collision",collision_ok)
		await ride(play,lane,0.0)
		await ride(play,lane,0.8)
	check("movement audio mixer drains before exit",await FeedbackAudioLifetime.shutdown(self))
	print("TERRAIN MODULE TRAVERSAL failures=",failures)
	quit(failures)

func check_single_module_collision(play: PeakWorldPlaytest,lane: int) -> void:
	play._reset(lane)
	for i in range(30):
		await physics_frame
	var route := play.data.routes[lane]
	var module := route.modules[0]
	var space := play.get_world_3d().direct_space_state
	var max_error := 0.0
	var missing := 0
	var bank_normals := 0
	# Sample the actual grid and both sides of each pad seam, plus interior.
	for local_z in [11.0,12.0,13.0,12.0+floorf(module.length_m/2),11.0+module.length_m,12.0+module.length_m,13.0+module.length_m]:
		for u in [-0.8,-0.4,0.0,0.4,0.8]:
			var point := play.data.route_point(lane,route.anchor.y+local_z,u)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,2))
			if hit.is_empty():
				missing += 1
			else:
				max_error = maxf(max_error,absf(hit.position.y-point.y))
				if local_z > 12.0 and local_z < 12.0+module.length_m and hit.normal.y < 0.85:
					bank_normals += 1
	print("COLLISION ", module.id," max_error=", max_error," missing=", missing," interior_bank_normals=",bank_normals)
	check(module.id + " collision and both seams", missing == 0 and max_error < 0.15 and bank_normals > 0)
	check(module.id + " starts grounded", play.penguin.grounded)

func ride(play: PeakWorldPlaytest,lane: int,across: float,minimum_ticks: int = 1200) -> void:
	var route := play.data.routes[lane]
	var module := route.modules[0]
	play._reset(lane)
	for i in range(30):
		await physics_frame
	var initial_resets := play.reset_count
	var peak := 0.0
	var max_offset := 0.0
	var air_frames := 0
	var surf_frames := 0
	var slide_frames := 0
	var camera_ok := true
	Input.action_press("move_forward")
	for tick in range(maxi(minimum_ticks,ceili(route.length_m()*12.0))):
		var p := play.penguin
		# Earn downhill momentum on the center approach before attempting a carve.
		# Release toward the fall line after bank contact; holding uphill for
		# the whole run is not a momentum-building surf input.
		var desire := across if p.position.z >= route.anchor.y+14.0 and p.position.z < route.anchor.y+12.0+module.length_m and surf_frames < 20 and tick < 600 else 0.0
		var target := play.data.route_point(lane,p.position.z+3.0,desire)
		var error := target.x-p.position.x-p.velocity.x*0.5
		if error > 0.7:
			Input.action_press("move_left")
			Input.action_release("move_right")
		elif error < -0.7:
			Input.action_press("move_right")
			Input.action_release("move_left")
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await physics_frame
		peak=maxf(peak,p.velocity.length())
		max_offset=maxf(max_offset,absf(p.position.x-play.data.route_point(lane,p.position.z,0.0).x))
		if not p.grounded:
			air_frames += 1
		elif p.movement_state == SurfMovementController.MovementState.SURF and p.position.z >= route.anchor.y+12.0 and p.position.z <= route.anchor.y+12.0+module.length_m:
			surf_frames += 1
		if p.belly_sliding:
			slide_frames += 1
		camera_ok = camera_ok and play.camera.global_position.is_finite() and play.camera.camera.global_position.is_finite()
		if play.finished or play.reset_count != initial_resets:
			break
	Input.action_release("move_forward")
	Input.action_release("move_left")
	Input.action_release("move_right")
	print("MODULE ",route.course_id," across=",across," time=",play.elapsed," finished=",play.finished," peak=",peak," offset=",max_offset," air=",air_frames," module_surf=",surf_frames," slide=",slide_frames," resets=",play.reset_count-initial_resets)
	check(route.course_id + " input-driven completion without reset or departure, across="+str(across),play.finished and play.reset_count==initial_resets and max_offset<8.0 and camera_ok)
	if across != 0.0:
		check(route.course_id + " genuine bank surf contact", surf_frames >= 10)

extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(label: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1
func _run() -> void:
	var catalog := CourseModuleCatalog.all()
	var names := {}
	for module in catalog:
		names[module.id] = true
	check("30 unique module profiles", catalog.size() == 30 and names.size() == 30)
	var seam_ok := true
	for module in catalog:
		for u in [-1.0, -0.4, 0.0, 0.4, 1.0]:
			var a := module.sample(0, u)
			var b := module.sample(1, u) - Vector3(0, -module.drop(), module.length_m)
			seam_ok = seam_ok and a.is_equal_approx(b)
	check("all 30 modules share identical entry and exit seams", seam_ok)
	var unique := {}
	var valid := true
	for tier in range(1, 4):
		for seed_value in range(1, 101):
			var route := DeterministicCourseGenerator.generate(seed_value, tier)
			valid = valid and route.identity() == DeterministicCourseGenerator.generate(seed_value, tier).identity()
			valid = valid and route.modules.size() == 10 and route.end.y < 86 and route.end.y > -100
			for i in range(route.modules.size()):
				valid = valid and route.modules[i].difficulty <= tier
				if i > 0:
					valid = valid and route.modules[i].id != route.modules[i-1].id
			unique[route.identity().get_slice(":", 3)] = true
	check("300 seeded routes reproducible, descending, tier-safe and non-repeating", valid)
	check("large layout diversity", unique.size() > 250)
	var path := "res://scenes/maps/course_07_rookie_ridge.tscn"
	check("Rookie Ridge playable scene exists", ResourceLoader.exists(path))
	if not ResourceLoader.exists(path):
		quit(failures)
		return
	change_scene_to_file(path)
	await process_frame
	await process_frame
	var course := current_scene as CoursePlay
	check("existing course runner and player wired", course != null and course.runner.course_def.course_id == "course_07")
	for i in range(45):
		await physics_frame
	check("spawn grounded", course.penguin.is_on_floor())
	var route := DeterministicCourseGenerator.generate(DeterministicCourseGenerator.OFFICIAL_SEED)
	check("official V1 course layout is frozen", route.identity() == "v1:2412:1:gentle_glide,right_sweep,snow_shelf,baby_halfpipe,right_sweep,long_drop,easy_slalom_left,little_dip,right_sweep,wide_meadow")
	print("Official layout: ", route.identity(), " length=", route.end.z+18, " descent=", 86-route.end.y)
	var space := course.get_world_3d().direct_space_state
	var collision_ok := true
	var bank_seen := false
	for origin in route.origins:
		for offset in [-0.8, 0.0, 0.8]:
			var point := route.sample(origin.z+3.0, offset)
			var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2, point-Vector3.UP*2, 2)
			var hit := space.intersect_ray(query)
			collision_ok = collision_ok and not hit.is_empty() and absf(hit.position.y-point.y) < 0.12
			if not hit.is_empty() and hit.normal.dot(Vector3.UP) < 0.85:
				bank_seen = true
	check("all sampled segments have matching rideable collision", collision_ok)
	check("banked ice has actual surf-angle collision normals",bank_seen)
	Input.action_press("move_forward")
	for i in range(2400):
		await physics_frame
		if not is_instance_valid(course) or course.runner.run_state == CourseRunner.RunState.FINISHED:
			break
	Input.action_release("move_forward")
	check("canonical route can finish with real input", is_instance_valid(course) and course.runner.run_state == CourseRunner.RunState.FINISHED)
	if is_instance_valid(course):
		print("Official completion: ", course.runner.run_time, " s")
	# The old standalone seed selector is retired; keep its generation/restart
	# contract tested directly. Canonical geographic seeds have separate tests.
	DeterministicCourseGenerator.selected_seed = 12345
	DeterministicCourseGenerator.practice = true
	change_scene_to_file(path)
	await process_frame
	await process_frame
	course = current_scene as CoursePlay
	check("legacy practice seed launches correct route", course.runner.course_def.course_id == "practice_ridge_v1_12345")
	var practice_route := (course.get_node("RookieRidgeRange") as RookieRidgeWorld).route.identity()
	reload_current_scene()
	await process_frame
	await process_frame
	course = current_scene as CoursePlay
	check("restart preserves exact practice layout", (course.get_node("RookieRidgeRange") as RookieRidgeWorld).route.identity() == practice_route)
	check("practice identity is isolated from fixed course",course.runner.course_def.course_id == "practice_ridge_v1_12345")
	DeterministicCourseGenerator.selected_seed = DeterministicCourseGenerator.OFFICIAL_SEED
	DeterministicCourseGenerator.practice = false
	change_scene_to_file(path)
	await process_frame
	await process_frame
	course = current_scene as CoursePlay
	check("fixed course identity restored after practice", course.runner.course_def.course_id == "course_07" and (course.get_node("RookieRidgeRange") as RookieRidgeWorld).route.identity() == route.identity())
	check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("PROCEDURAL COURSE failures=", failures)
	quit(failures)

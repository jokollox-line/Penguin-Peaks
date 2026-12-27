extends "res://tests/terrain_module_traversal.gd"
## Exercise eight more exact profiles with the same input harness.

func _run() -> void:
	var data := PeakWorldDefinition.generate(2412)
	data.routes.clear()
	# Keep the original suite separate; this one exercises the new library.
	var ids := PeakWorldDefinition.EXTRA_TEMPLATE_IDS
	var templates: Array[ParametricCourseModule] = []
	for module in PeakWorldDefinition.builder_templates():
		if module.id in ids:
			templates.append(module)
	for i in range(templates.size()):
		var route := PeakRoute.new()
		route.course_id = "qa-" + templates[i].id
		route.course_seed = 2412
		route.anchor = Vector2i(-200 + 44*i, 0)
		route.modules.append(templates[i])
		data.routes.append(route)
	var validation := data.validate()
	check("eight additional templates accepted: "+validation,templates.size()==ids.size() and validation.is_empty())
	if templates.size()!=ids.size() or not validation.is_empty():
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
	check("movement audio mixer drains before exit",await FeedbackAudioLifetime.shutdown(self))
	print("EXTRA MODULE TRAVERSAL failures=",failures)
	quit(failures)

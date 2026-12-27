extends SceneTree
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(message: String, condition: bool) -> void:
	print(("PASS: " if condition else "FAIL: ") + message)
	if not condition:
		failures += 1

func _frames() -> void:
	await process_frame
	await process_frame

func _ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func _click(button: Button) -> void:
	var position := button.get_global_rect().get_center()
	print("CLICK ",button.name," rect=",button.get_global_rect()," viewport=",root.get_visible_rect())
	for down in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		mouse.position = position
		mouse.global_position = position
		mouse.pressed = down
		root.push_input(mouse, true)
		await process_frame

func _run() -> void:
	change_scene_to_file("res://scenes/hub/main.tscn")
	await _frames()
	# Legacy courses are still regression fixtures, but are no longer public menu entries.
	var fixture_paths := ["course_01_first_flight", "course_02_cold_rush", "course_03_against_gravity", "course_04_mountain_pass", "course_05_flipper_forest", "course_06_glacier_valley"]
	for i in range(1, 7):
		var path := "res://scenes/maps/%s.tscn" % fixture_paths[i - 1]
		_check("legacy course %d fixture loads" % i, change_scene_to_file(path) == OK)
		await _frames()
		var course := current_scene as CoursePlay
		_check("course %d enters correct scene" % i, course != null and course.runner.course_def.course_id == "course_%02d" % i)
		if course == null:
			quit(1)
			return
		await _ticks(45)
		_check("course %d spawn grounded" % i, course.penguin.is_on_floor())
		var pos := course.penguin.position
		Input.action_press("move_forward")
		await _ticks(75)
		Input.action_release("move_forward")
		var dir := -1.0 if i == 4 else 1.0
		_check("course %d forward toward route" % i, (course.penguin.position.z - pos.z) * dir > 0.5)
		print("GATE TRACE course=", i, " position=", course.penguin.position, " velocity=", course.penguin.velocity, " state=", course.runner.run_state)
		_check("course %d gate starts run" % i, course.runner.run_state == CourseRunner.RunState.ACTIVE)
		# Course 1 is the introductory direct route and should be finishable with W.
		if i == 1:
			Input.action_press("move_forward")
			for tick in range(600):
				await physics_frame
				if course.runner.run_state == CourseRunner.RunState.FINISHED:
					break
			Input.action_release("move_forward")
			print("FINISH TRACE position=", course.penguin.position, " velocity=", course.penguin.velocity, " state=", course.runner.run_state)
			_check("First Flight direct route completes without teleport", course.runner.run_state == CourseRunner.RunState.FINISHED and course.runner.run_time > 0)
		var nav := course.get_node("PlaytestNavigation") as PlaytestNavigation
		var event := InputEventAction.new()
		event.action = "ui_cancel"
		event.pressed = true
		Input.parse_input_event(event)
		await _frames()
		_check("course %d pause shows menu" % i, paused and nav.menu.visible)
		var elapsed := course.runner.get_run_time()
		await create_timer(0.15, true).timeout
		_check("course %d pause freezes timer" % i, is_equal_approx(course.runner.get_run_time(), elapsed))
		var stack := nav.menu.get_node("RootPanel/VBoxContainer")
		_check("course %d pause buttons inside viewport" % i, root.get_visible_rect().has_point((stack.get_node("BtnResume") as Button).get_global_rect().get_center()))
		await _click(stack.get_node("BtnResume") as Button)
		_check("course %d resume" % i, not paused and not nav.menu.visible)
		nav._pause()
		await _click(stack.get_node("BtnRestart") as Button)
		await _frames()
		_check("course %d restart" % i, current_scene != course and not paused)
		nav = current_scene.get_node("PlaytestNavigation") as PlaytestNavigation
		nav._pause()
		await _click(nav.menu.get_node("RootPanel/VBoxContainer/BtnMainMenu") as Button)
		await _frames()
		_check("course %d returns to selector" % i, current_scene is Main and not paused)
	# Verify the real mountain-first menu using actual pointer clicks, not obsolete node names.
	var hub := current_scene as Main
	_check("mountain-first menu visible", _find_button(hub, "Explore Mountain") != null and _find_button(hub, "Peak Builder") != null)
	var summit_button := _find_button(hub,"Start at Summit")
	_check("summit descent is available from the hub",summit_button!=null)
	if summit_button==null:
		quit(1)
		return
	await _click(summit_button)
	await _frames()
	var summit := current_scene as PeakWorldPlaytest
	for i in range(50): await physics_frame
	_check("hub summit action starts at actual mountain top",summit!=null and summit.summit_descent and summit.penguin.grounded and summit.penguin.position.distance_to(PeakRangeTerrain.summit())<2.0)
	change_scene_to_file("res://scenes/hub/main.tscn")
	await _frames()
	hub=current_scene as Main
	await _click(_find_button(hub, "Explore Mountain"))
	await _frames()
	var map := current_scene as PeakBuilderEditor
	_check("public map previews the same surf-adventure scenery",map!=null and map.mountain.has_node("SurfAdventureScenery/SummitSurfClub") and map.mountain.has_node("SurfAdventureScenery/RiverBaseCamp"))
	_check("public mountain map is read only", map!=null and map.map_only and not map.seed_field.is_visible_in_tree() and not map.route_picker.is_visible_in_tree() and map.explore_button.is_visible_in_tree())
	if map==null:
		quit(1)
		return
	for i in range(3):
		await physics_frame
	# Actual map click projects onto the expanded basin collision.
	map.camera.position=Vector3(10,180,420)
	map.camera.look_at(Vector3(10,0,420),Vector3.FORWARD)
	var pin := Vector3(10,map.data.terrain_height(10,420),420)
	var click := InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=map.camera.unproject_position(pin)
	map._preview_input(click)
	for i in range(3):
		await physics_frame
	_check("outer mountain map pin picks precise collidable terrain",map.picked_spawn.is_finite() and Vector2(map.picked_spawn.x,map.picked_spawn.z).distance_to(Vector2(10,420))<1.0)
	if not map.picked_spawn.is_finite():
		quit(1)
		return
	await _click(map.explore_button)
	await _frames()
	var roam := current_scene as PeakWorldPlaytest
	for i in range(50):
		await physics_frame
	_check("free roam spawns in outer basin without a race timer",roam!=null and roam.penguin.grounded and roam.start_time<0 and Vector2(roam.penguin.position.x,roam.penguin.position.z).distance_to(Vector2(10,420))<2.0)
	# Return through the real public map, then use its direct freeride action.
	var return_to_map := InputEventAction.new()
	return_to_map.action="ui_cancel"
	return_to_map.pressed=true
	root.push_input(return_to_map,true)
	await _frames()
	map=current_scene as PeakBuilderEditor
	_check("map contains both formations and the direct Crest freeride action",map!=null and map.mountain.has_node("IceCathedral") and map.mountain.has_node("CrestCurl") and map.crest_button!=null and not map.crest_button.disabled)
	if map==null or map.crest_button==null:
		quit(1)
		return
	await _click(map.crest_button)
	await _frames()
	var crest := current_scene as PeakWorldPlaytest
	await _ticks(60)
	_check("Crest freeride button spawns on rideable shelf in canonical world",crest!=null and crest.penguin.grounded and crest.start_time<0 and crest.penguin.position.distance_to(FrozenWavesFormations.shelf_spawn())<1.5)
	change_scene_to_file("res://scenes/hub/main.tscn")
	await _frames()
	hub=current_scene as Main
	await _click(_find_button(hub, "Race"))
	await _frames()
	var route_button := _find_button(hub,"Frozen Waves  ·  3300m")
	_check("mountain race list contains Frozen Waves", route_button != null)
	if route_button == null:
		quit(1)
		return
	await _click(route_button)
	await _frames()
	_check("Frozen Waves race opens canonical mountain at its start", current_scene is PeakWorldPlaytest and (current_scene as PeakWorldPlaytest).data.routes[(current_scene as PeakWorldPlaytest).lane].is_frozen_waves())
	change_scene_to_file("res://scenes/hub/main.tscn")
	await _frames()
	hub = current_scene as Main
	await _click(_find_button(hub, "Developer Tools"))
	await _frames()
	await _click(_find_button(hub, "Surf Lab 2.0"))
	await _frames()
	_check("Surf Lab 2.0 selectable", current_scene is SurfTransferLab)
	var lab_nav := current_scene.get_node("PlaytestNavigation") as PlaytestNavigation
	lab_nav._pause()
	await _frames()
	await _click(lab_nav.menu.get_node("RootPanel/VBoxContainer/BtnMainMenu") as Button)
	await _frames()
	_check("surf lab returns to hub", current_scene is Main)
	hub = current_scene as Main
	await _click(_find_button(hub, "Developer Tools"))
	await _frames()
	await _click(_find_button(hub, "Legacy Physics Lab"))
	await _frames()
	_check("legacy physics laboratory selectable", current_scene.scene_file_path.ends_with("physics_lab.tscn"))
	lab_nav = current_scene.get_node("PlaytestNavigation") as PlaytestNavigation
	lab_nav._pause()
	await _frames()
	await _click(lab_nav.menu.get_node("RootPanel/VBoxContainer/BtnMainMenu") as Button)
	await _frames()
	_check("legacy lab returns to hub", current_scene is Main)
	hub = current_scene as Main
	await _click(_find_button(hub, "Developer Tools"))
	await _frames()
	await _click(_find_button(hub, "Penguin Animation Preview"))
	await _frames()
	_check("character preview selectable", current_scene.scene_file_path.ends_with("character_showcase.tscn"))
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	root.push_input(back, true)
	await _frames()
	_check("character preview returns to hub", current_scene is Main)
	_check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("COURSE NAVIGATION failures=", failures)
	quit(failures)

func _find_button(hub: Main, title: String) -> Button:
	for node in hub.menu.find_children("*", "Button", true, false):
		if node.text == title:
			return node as Button
	return null

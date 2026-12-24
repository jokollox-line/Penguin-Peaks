extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(label: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:
		failures += 1
func _run() -> void:
	var data := PeakWorldDefinition.generate(2412)
	check("ten existing templates",PeakWorldDefinition.templates().size()==10)
	check("three routes share seeded geometry",data.routes.size()==3 and data.validate().is_empty())
	check("same seed same full definition",data.fingerprint()==PeakWorldDefinition.generate(2412).fingerprint())
	var other := PeakWorldDefinition.generate(2413)
	check("different seed changes courses",data.fingerprint()!=other.fingerprint())
	var same_mountain := true
	for x in range(-132,133,11):
		for z in range(-28,321,12):
			same_mountain = same_mountain and is_equal_approx(data.terrain_height(x,z),other.terrain_height(x,z))
	check("every seed uses the same canonical base mountain",same_mountain)
	var original := data.fingerprint()
	var regenerated := data.regenerate_route(1,756312)
	check("selected route seed regenerates deterministically",regenerated != null and regenerated.fingerprint()==data.regenerate_route(1,756312).fingerprint() and regenerated.fingerprint()!=original)
	check("replaying original route seed reproduces bootstrap profile",data.regenerate_route(1,data.routes[1].course_seed).fingerprint()==original)
	check("invalid route or seed cannot replace an existing course",data.regenerate_route(-1,15)==null and data.regenerate_route(1,0)==null and data.fingerprint()==original)
	var unaffected := true
	for lane in [0,2]:
		for z in range(-28,321,4):
			for u in [-1.0,0.0,1.0]:
				unaffected = unaffected and regenerated.route_point(lane,z,u).is_equal_approx(data.route_point(lane,z,u))
	check("regeneration leaves both neighboring course profiles unchanged",unaffected and data.fingerprint()==original)
	var copy := regenerated.copy_world()
	copy.routes[0].modules[0].length_m += 1
	check("independent editable copy",copy.fingerprint()!=regenerated.fingerprint())
	var path := "user://peak_builder_test.tres"
	check("save world",copy.save_world(path)==OK)
	var loaded := PeakWorldDefinition.load_world(path)
	check("exact save/load round trip includes route seed",loaded != null and loaded.fingerprint()==copy.fingerprint() and loaded.routes[1].course_seed==756312)
	DirAccess.remove_absolute(path)
	var legacy := data.copy_world()
	legacy.version = 1
	for route in legacy.routes:
		route.course_seed = 0
	check("legacy resource fixture saved",ResourceSaver.save(legacy,path)==OK)
	var migrated := PeakWorldDefinition.load_world(path)
	check("legacy modules migrate without overwriting original file",migrated != null and migrated.version==PeakWorldDefinition.VERSION and migrated.routes[0].modules[0].id==legacy.routes[0].modules[0].id and (ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as PeakWorldDefinition).version==1)
	DirAccess.remove_absolute(path)
	var valid := true
	for seed in range(1,101):
		valid = valid and PeakWorldDefinition.generate(seed).validate().is_empty()
	check("100 seed definitions validated",valid)
	check("editor scene exists",ResourceLoader.exists("res://scenes/maps/peak_builder/editor.tscn"))
	check("playtest scene exists",ResourceLoader.exists("res://scenes/maps/peak_builder/playtest.tscn"))
	# Test the real editor, its mutation history and scene transition.
	change_scene_to_file("res://scenes/hub/main.tscn")
	await process_frame
	await process_frame
	var hub := current_scene as Main
	var button := hub.find_child("PeakBuilderButton",true,false) as Button
	check("hub exposes visible Peak Builder",button!=null and button.is_visible_in_tree() and root.get_visible_rect().has_point(button.get_global_rect().get_center()))
	if button == null:
		quit(1)
		return
	button.pressed.emit()
	await process_frame
	await process_frame
	var editor := current_scene as PeakBuilderEditor
	check("native editor instantiates with actual 3D mesh",editor != null and editor.mountain != null and editor.camera.current)
	if editor == null:
		quit(1)
		return
	var visible_controls := true
	for item in editor.find_children("*","Button",true,false):
		var control := item as Control
		if control.is_visible_in_tree():
			visible_controls = visible_controls and root.get_visible_rect().has_point(control.get_global_rect().get_center())
	check("editor controls fit 1280x720 viewport",visible_controls)
	var initial := editor.data.fingerprint()
	editor.seed_field.text = "756312"
	editor._generate()
	check("editor seed only regenerates selected route",editor.data.routes[0].course_seed==756312 and editor.data.routes[1].course_seed==data.routes[1].course_seed and editor.data.routes[2].course_seed==data.routes[2].course_seed)
	editor._undo()
	check("undo restores the original route and seed",editor.data.fingerprint()==initial)
	editor._add()
	check("insert template updates shared document",editor.data.routes[0].modules.size()==6 and editor.data.fingerprint()!=initial)
	editor._undo()
	check("undo restores exact original",editor.data.fingerprint()==initial)
	editor._redo()
	check("redo restores inserted module",editor.data.routes[0].modules.size()==6)
	(editor.inputs["length_m"] as SpinBox).value=33
	editor._apply()
	check("inspector parameter applied",editor.data.routes[0].modules[editor.module_index].length_m==33)
	editor._play()
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	check("playtest uses exact editor document",play != null and play.data.fingerprint()==PeakWorldDefinition.working.fingerprint())
	if play == null:
		quit(1)
		return
	for i in range(30):
		await physics_frame
	check("real penguin is grounded on shared collision",play.penguin.is_on_floor())
	var space := play.get_world_3d().direct_space_state
	var collision_ok := true
	var bank_seen := false
	for lane in range(3):
		for z in [3.0,18.0,42.0,play.data.routes[lane].length_m()-4]:
			for u in [-0.8,0.0,0.8]:
				var point := play.data.route_point(lane,z,u)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,2))
				collision_ok = collision_ok and not hit.is_empty() and absf(hit.position.y-point.y)<0.2
				if not hit.is_empty() and hit.normal.dot(Vector3.UP)<0.85:
					bank_seen=true
	check("all three courses use matching collision",collision_ok)
	check("real banked surf normals",bank_seen)
	var connected := true
	for z in [-24.0,100.0,316.0]:
		for x in range(-120,121,4):
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,140,z),Vector3(x,-15,z),2))
			connected = connected and not hit.is_empty()
	check("continuous collidable summit, snow flanks and valley",connected)
	Input.action_press("move_forward")
	for i in range(120):
		await physics_frame
	Input.action_release("move_forward")
	check("existing movement controller progresses on route",play.penguin.position.z>3.0)
	# Set up a real free-roam walk across the common valley, no auto-route snap.
	var start_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-64,140,315),Vector3(-64,-15,315),2))
	if not start_hit.is_empty():
		play.penguin.position=start_hit.position+Vector3.UP*0.75
		play.penguin.reset_movement()
		for i in range(30):
			await physics_frame
		Input.action_press("move_left")
		for i in range(1000):
			await physics_frame
			if play.penguin.position.x>-14:
				break
		Input.action_release("move_left")
		check("penguin freely traverses shared valley toward next route",play.penguin.position.x>-14 and play.penguin.position.z>280)
	else:
		check("valley collision available",false)
	# Switch back using the scene input handler, preserving the edited document.
	var fingerprint := play.data.fingerprint()
	var escape := InputEventAction.new()
	escape.action="ui_cancel"
	escape.pressed=true
	play._input(escape)
	await process_frame
	await process_frame
	editor=current_scene as PeakBuilderEditor
	check("return to editor preserves exact edits",editor!=null and editor.data.fingerprint()==fingerprint)
	# Choose a real point via the mountain preview, then spawn on the same collision.
	if editor != null:
		for i in range(3):
			await physics_frame
		var desired := Vector3(30,editor.data.terrain_height(30,315),315)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = editor.camera.unproject_position(desired)
		editor._preview_input(click)
		for i in range(3):
			await physics_frame
		var selected := editor.picked_spawn
		check("mountain preview click picks a collision point and enables Explore",selected.is_finite() and Vector2(selected.x,selected.z).distance_to(Vector2(30,315)) < 2.0 and not editor.explore_button.disabled)
		if selected.is_finite():
			editor.explore_button.pressed.emit()
			await process_frame
			await process_frame
			play=current_scene as PeakWorldPlaytest
			check("Explore enters the same world",play != null and play.data.fingerprint()==fingerprint)
			if play != null:
				for i in range(30):
					await physics_frame
				check("free explore spawns grounded at picked location, without starting a timer",play.penguin.is_on_floor() and Vector2(play.penguin.position.x,play.penguin.position.z).distance_to(Vector2(selected.x,selected.z))<2.0 and play.start_time<0)
				play.penguin.position+=Vector3(10,0,0)
				var restart := InputEventAction.new()
				restart.action="restart"
				restart.pressed=true
				play._input(restart)
				check("free roam restart remembers pin",play.penguin.position.distance_to(selected+Vector3.UP*0.75)<0.1)
				var key := InputEventKey.new()
				key.keycode=KEY_2
				key.pressed=true
				play._input(key)
				check("route start remains accessible from free roaming",play.penguin.position.distance_to(play.data.route_point(1,0,0)+Vector3.UP*0.75)<0.1 and not play.roam_spawn.is_finite())
	print("PEAK BUILDER failures=",failures)
	quit(failures)

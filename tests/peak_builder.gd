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
	check("different seed changes definition and geography",data.fingerprint()!=PeakWorldDefinition.generate(2413).fingerprint() and not is_equal_approx(data.terrain_height(22,90),PeakWorldDefinition.generate(2413).terrain_height(22,90)))
	var copy := data.copy_world()
	copy.routes[0].modules[0].length_m += 1
	check("independent editable copy",copy.fingerprint()!=data.fingerprint())
	var path := "user://peak_builder_test.tres"
	check("save world",copy.save_world(path)==OK)
	var loaded := PeakWorldDefinition.load_world(path)
	check("exact save/load round trip",loaded != null and loaded.fingerprint()==copy.fingerprint())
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
	print("PEAK BUILDER failures=",failures)
	quit(failures)

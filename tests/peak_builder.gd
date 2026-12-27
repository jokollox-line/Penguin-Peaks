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
	# Course registry contract: adding a course never replaces a prior entry.
	var registered := data.create_course(12345,Vector2(-108,30))
	check("new geographical course appends to existing world",registered != null and registered.routes.size()==4 and data.routes.size()==3)
	if registered == null:
		quit(1)
		return
	check("new course stores snapped anchor and stable identity",registered.routes[3].anchor==Vector2i(-108,30) and not registered.routes[3].course_id.is_empty() and registered.routes[3].course_seed==12345)
	check("same seed and picked location yield identical registry",registered.fingerprint()==data.create_course(12345,Vector2(-108,30)).fingerprint())
	check("duplicate and conflicting additions are rejected without changing registry",registered.create_course(12345,Vector2(-108,30))==null and registered.create_course(98765,Vector2(-64,50))==null and registered.routes.size()==4)
	check("invalid seed and locations outside buildable terrain are rejected",data.create_course(0)==null and data.create_course(1,Vector2(PeakWorldDefinition.X_MAX+1,50))==null and data.create_course(1,Vector2(108,PeakWorldDefinition.Z_MAX-1))==null)
	var random_seed := 0
	var seeded: PeakWorldDefinition
	for seed in range(1,200):
		seeded=data.create_course(seed)
		if seeded!=null:
			random_seed=seed
			break
	check("seed alone chooses a reproducible usable geographic location",seeded!=null and seeded.routes[3].anchor==PeakWorldDefinition.seed_anchor(random_seed) and data.create_course(random_seed).fingerprint()==seeded.fingerprint())
	var short_course := data.create_course(12345,Vector2(108,PeakWorldDefinition.Z_MAX-96))
	check("near-valley courses shorten to fit without clipping",short_course!=null and short_course.routes[3].modules.size()<5 and short_course.routes[3].footprint().end.y<=PeakWorldDefinition.Z_MAX)
	# The registry is geographical, not merely a wider set of fixed X lanes.
	var sequential: PeakWorldDefinition
	for seed in range(1,100):
		sequential=data.create_course(seed,Vector2(-64,226))
		if sequential!=null:
			break
	check("same X can hold a non-overlapping downhill course",sequential!=null and sequential.routes[3].anchor==Vector2i(-64,226) and not sequential.routes[3].footprint().intersects(sequential.routes[0].footprint()))
	if sequential!=null:
		var conflict := sequential.copy_world()
		conflict.routes[0].modules.append(PeakWorldDefinition.templates()[0])
		check("extending an existing course into another footprint is rejected",not conflict.validate().is_empty() and sequential.validate().is_empty())
	var old := registered.routes[3]
	var replaced := registered.regenerate_route(3,678)
	check("explicit regeneration retains course identity and anchor",replaced!=null and replaced.routes[3].course_id==old.course_id and replaced.routes[3].anchor==old.anchor)
	var same_old := true
	for lane in range(3):
		for z in range(-24,300,4):
			for u in [-1.0,0.0,1.0]:
				same_old = same_old and data.route_point(lane,z,u).is_equal_approx(registered.route_point(lane,z,u))
	check("all original course profiles are unchanged by appended route",same_old)
	var registry_path := "user://peak_registry_test.tres"
	check("registry saves with geographic anchors",registered.save_world(registry_path)==OK)
	var registry_loaded := PeakWorldDefinition.load_world(registry_path)
	check("registry reload preserves all course identities and coordinates",registry_loaded!=null and registry_loaded.fingerprint()==registered.fingerprint() and registry_loaded.routes[3].course_id==old.course_id)
	DirAccess.remove_absolute(registry_path)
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
		route.course_id = ""
		route.anchor = Vector2i.ZERO
	check("legacy resource fixture saved",ResourceSaver.save(legacy,path)==OK)
	var migrated := PeakWorldDefinition.load_world(path)
	check("legacy modules migrate without overwriting original file",migrated != null and migrated.version==PeakWorldDefinition.VERSION and migrated.routes[0].modules[0].id==legacy.routes[0].modules[0].id and (ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as PeakWorldDefinition).version==1)
	DirAccess.remove_absolute(path)
	var legacy_v2 := data.copy_world()
	legacy_v2.version = 2
	for route in legacy_v2.routes:
		route.course_id = ""
		route.anchor = Vector2i.ZERO
	check("V2 fixture saved",ResourceSaver.save(legacy_v2,path)==OK)
	migrated = PeakWorldDefinition.load_world(path)
	check("V2 migrates original seeded locations and identities",migrated!=null and migrated.fingerprint()==data.fingerprint())
	DirAccess.remove_absolute(path)
	var valid := true
	for seed in range(1,101):
		valid = valid and PeakWorldDefinition.generate(seed).validate().is_empty()
	check("100 seed definitions validated",valid)
	check("editor scene exists",ResourceLoader.exists("res://scenes/maps/peak_builder/editor.tscn"))
	check("playtest scene exists",ResourceLoader.exists("res://scenes/maps/peak_builder/playtest.tscn"))
	# Test the original three-route fixture, independently of the new default showcase.
	PeakWorldDefinition.working = data.copy_world()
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
	var locked_index := -1
	var tunnel_index := -1
	var library := PeakWorldDefinition.builder_templates()
	for i in range(library.size()):
		if library[i].id=="snow_shelf": locked_index=i
		if library[i].id==IceTunnelModule.ID: tunnel_index=i
	check("all thirty catalog templates plus transfer, tunnel and fork are exposed",editor.template_picker.item_count==33 and locked_index>=0 and tunnel_index>=0)
	if locked_index>=0:
		editor.template_picker.select(locked_index)
		editor._replace()
		var descent := editor.inputs["extra_drop"] as SpinBox
		check("fixed snow shelf displays negative drop without clamping",editor.data.routes[0].modules[editor.module_index].id=="snow_shelf" and is_equal_approx(descent.value,-0.7) and not descent.editable)
		var fixed_fingerprint := editor.data.fingerprint()
		editor._apply()
		check("apply cannot modify exact fixed template",editor.data.fingerprint()==fixed_fingerprint)
		editor._undo()
		check("undo restores normal editable bounds",editor.data.fingerprint()==initial and descent.editable and is_equal_approx(descent.min_value,0.0))
		editor.template_picker.select(0)
	if tunnel_index>=0:
		editor.template_picker.select(tunnel_index)
		editor._add()
		for i in range(3): await physics_frame
		var tunnel_body := editor.mountain.get_node_or_null("IceTunnel_0_1")
		check("editor inserts tunnel with actual preview shell collision",editor.data.routes[0].modules[1].id==IceTunnelModule.ID and tunnel_body is StaticBody3D and tunnel_body.get_node_or_null("CollisionShape3D")!=null and not (editor.inputs["length_m"] as SpinBox).editable)
		editor._undo()
		check("undo removes tunnel shell and restores original world",editor.data.fingerprint()==initial and editor.mountain.get_node_or_null("IceTunnel_0_1")==null)
		editor.template_picker.select(0)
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
	# The mesh and collision outside a new footprint must remain unchanged.
	for i in range(3):
		await physics_frame
	var samples := [Vector2(-64,42),Vector2(-81,75),Vector2(0,83),Vector2(64,130),Vector2(-108,310),Vector2(30,315),Vector2(-100,0)]
	var old_heights: Array[float] = []
	var preview_space := editor.preview_root.get_world_3d().direct_space_state
	for p in samples:
		var hit := preview_space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,140,p.y),Vector3(p.x,-15,p.y),2))
		old_heights.append(hit.position.y if not hit.is_empty() else INF)
	var before_append := editor.data.fingerprint()
	editor.seed_field.text="12345"
	# Use the actual preview picking path, with an overhead view at an empty site.
	editor.camera.position=Vector3(-108,180,30)
	editor.camera.look_at(Vector3(-108,0,30),Vector3.FORWARD)
	var create_click := InputEventMouseButton.new()
	create_click.button_index=MOUSE_BUTTON_LEFT
	create_click.pressed=true
	create_click.position=editor.camera.unproject_position(Vector3(-108,editor.data.terrain_height(-108,30),30))
	editor._preview_input(create_click)
	for i in range(3):
		await physics_frame
	check("actual mountain click selects the geographical build site",editor.picked_spawn.is_finite() and Vector2(editor.picked_spawn.x,editor.picked_spawn.z).distance_to(Vector2(-108,30))<0.5)
	editor._create_course(true)
	check("editor appends course at pin and selects it",editor.data.routes.size()==4 and editor.lane==3 and editor.route_picker.item_count==4 and editor.data.routes[3].anchor==Vector2i(-108,30))
	var after_append := editor.data.fingerprint()
	editor._undo()
	check("undo removes newly registered course without changing prior registry",editor.data.fingerprint()==before_append and editor.route_picker.item_count==3)
	editor._redo()
	check("redo restores registered course and anchor",editor.data.fingerprint()==after_append and editor.route_picker.item_count==4)
	for i in range(3):
		await physics_frame
	var stable_collision := true
	preview_space=editor.preview_root.get_world_3d().direct_space_state
	for i in range(samples.size()):
		var p = samples[i]
		var hit := preview_space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,140,p.y),Vector3(p.x,-15,p.y),2))
		stable_collision=stable_collision and not hit.is_empty() and absf(hit.position.y-old_heights[i])<0.001
	check("actual collision outside appended footprint stays identical",stable_collision)
	var extra_seed := 0
	for seed in range(1,200):
		if editor.data.create_course(seed)!=null:
			extra_seed=seed
			break
	if extra_seed>0:
		editor.seed_field.text=str(extra_seed)
		editor._create_course(false)
		check("editor creates seed-selected course without a pin",editor.data.routes.size()==5 and editor.data.routes[4].anchor==PeakWorldDefinition.seed_anchor(extra_seed))
		editor._undo()
		check("undo restores the four-course registry",editor.data.fingerprint()==after_append)
	else:
		check("editor creates seed-selected course without a pin",false)
	editor._update_camera()
	editor._select_route(0)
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
	for lane in range(play.data.routes.size()):
		for distance in [3.0,18.0,42.0,play.data.routes[lane].length_m()-4]:
			var z: float = play.data.routes[lane].anchor.y+distance
			for u in [-0.8,0.0,0.8]:
				var point := play.data.route_point(lane,z,u)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,2))
				collision_ok = collision_ok and not hit.is_empty() and absf(hit.position.y-point.y)<0.2
				if not hit.is_empty() and hit.normal.dot(Vector3.UP)<0.85:
					bank_seen=true
	check("every registered course uses matching collision",collision_ok)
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
		if not selected.is_finite():
			print("PIN TRACE screen=",click.position," viewport=",editor.viewport.size," camera=",editor.camera.position," status=",editor.status.text)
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
				key.keycode=KEY_4
				play._input(key)
				var fourth := play.data.routes[3]
				check("new registered course can be selected and spawns at its own start",play.lane==3 and play.penguin.position.distance_to(play.data.route_point(3,fourth.anchor.y,0)+Vector3.UP*0.75)<0.1)
				for i in range(30):
					await physics_frame
				Input.action_press("move_forward")
				for i in range(120):
					await physics_frame
					if play.start_time>=0:
						break
				Input.action_release("move_forward")
				check("new course starts its own timing with real forward input",play.lane==3 and play.start_time>=0)
	check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("PEAK BUILDER failures=",failures)
	quit(failures)

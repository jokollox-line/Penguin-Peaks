extends "res://tests/terrain_module_traversal.gd"
## Test actual installed world lines, not merely the catalog or test fixtures.

func _run() -> void:
	var baseline := PeakWorldDefinition.generate(2412).with_showcase().with_frozen_waves()
	var original := baseline.fingerprint()
	var world := baseline.with_terrain_showcases()
	check("seven named default lines appended; original unchanged", world.routes.size()==baseline.routes.size()+7 and baseline.fingerprint()==original and world.validate().is_empty())
	if world.routes.size()!=baseline.routes.size()+7:
		quit(1)
		return
	check("default installation is idempotent",world.with_terrain_showcases().fingerprint()==world.fingerprint())
	var copied := world.copy_world()
	copied.routes.resize(baseline.routes.size())
	check("existing route revisions unchanged",copied.fingerprint()==original and PeakWorldDefinition.templates().size()==10)
	var occupied := baseline.create_course(12345,Vector2(-108,0))
	check("occupied user site can be preserved",occupied!=null)
	if occupied!=null:
		var extended := occupied.with_terrain_showcases()
		check("occupied site is skipped without replacing user route",extended.routes.size()==occupied.routes.size()+6 and extended.routes[occupied.routes.size()-1].course_id==occupied.routes.back().course_id and not extended.routes.any(func(route): return route.course_id=="crown-carves"))
	var modified := world.copy_world()
	var locked: ParametricCourseModule = modified.routes[7].modules[0]
	check("exact advanced profile accepted",locked.id=="snow_shelf" and PeakWorldDefinition.fixed_template_matches(locked))
	locked.extra_drop = 0.1
	check("reject edited fixed geometry, even within normal bounds",not modified.validate().is_empty())
	var alternate := baseline.copy_world()
	alternate.routes[0].modules[1]=IceTunnelModule.template()
	var offset := float(alternate.routes[0].anchor.y)+12.0+alternate.routes[0].modules[0].length_m
	var other_shell := IceTunnelModule.shell_mesh(alternate,0,offset)
	check("tunnel reusable after an ordinary module",alternate.validate().is_empty() and absf(other_shell.get_aabb().position.z-offset-IceTunnelModule.PORTAL_INSET)<0.01 and absf(other_shell.get_aabb().get_center().x-alternate.routes[0].anchor.x)<0.01)
	alternate.routes[0].modules[1].length_m+=1.0
	check("unsafe tunnel geometry edits rejected",not alternate.validate().is_empty())
	var path := "user://qa_terrain_showcase.tres"
	check("expanded registry can save",world.save_world(path)==OK)
	var loaded := PeakWorldDefinition.load_world(path)
	check("expanded registry reload is exact",loaded!=null and loaded.fingerprint()==world.fingerprint())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var ids := {}
	for lane in range(baseline.routes.size(),world.routes.size()):
		for module in world.routes[lane].modules:
			ids[module.id]=true
	check("all twenty extra variants installed on map lines",(PeakWorldDefinition.EXTRA_TEMPLATE_IDS+PeakWorldDefinition.ADVANCED_TEMPLATE_IDS).all(func(id): return ids.has(id)))
	var all_ids := {}
	for route in world.routes:
		for module in route.modules:
			all_ids[module.id]=true
	check("every catalogue profile appears in the actual default mountain",CourseModuleCatalog.all().all(func(module): return all_ids.has(module.id)))
	# Enter through the same fresh-world default path as a new player.
	PeakWorldDefinition.working = null
	PeakWorldDefinition.play_route = 0
	PeakWorldDefinition.summit_descent = false
	PeakWorldDefinition.roam_spawn = Vector3.INF
	check("fresh world exposes all seven lines",PeakWorldDefinition.current_world().fingerprint()==world.fingerprint())
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	if play==null or play.data.fingerprint()!=world.fingerprint():
		check("actual fresh map launch uses expanded registry",false)
		quit(1)
		return
	print("SHOWCASE MESH chunks=",play.world.chunk_count," triangles=",play.world.triangle_count," build_ms=",play.world.build_ms)
	check("expanded map retains existing chunk/triangle budget",play.world.chunk_count<=200 and play.world.triangle_count<650000)
	for lane in range(baseline.routes.size(),world.routes.size()):
		# Twin Glacier has its own mandatory-transfer integration suite.
		if world.routes[lane].course_id in ["twin-glacier","forked-glacier"]: continue
		# Switch to the actual numbered route input, just as in free roam.
		var key := InputEventKey.new()
		key.keycode=KEY_0 if lane==9 else KEY_1+lane
		key.pressed=true
		play._input(key)
		for tick in range(30): await physics_frame
		var route := play.data.routes[lane]
		check(route.display_name()+" selectable and grounded",play.lane==lane and play.penguin.grounded)
		var cursor := float(route.anchor.y)+12.0
		var missing := 0
		var max_error := 0.0
		for module in route.modules:
			for z in [cursor-1.0,cursor,cursor+1.0,cursor+floorf(module.length_m/2),cursor+module.length_m]:
				for u in [-0.8,-0.4,0.0,0.4,0.8]:
					var point := play.data.route_point(lane,z,u)
					var hit := play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,2))
					if hit.is_empty(): missing+=1
					else: max_error=maxf(max_error,absf(hit.position.y-point.y))
			cursor+=module.length_m
		print("SHOWCASE COLLISION ",route.course_id," missing=",missing," error=",max_error)
		check(route.display_name()+" connected terrain collision",missing==0 and max_error<0.15)
		if route.course_id=="ice-tunnel":
			var space := play.get_world_3d().direct_space_state
			var center := play.data.route_point(lane,route.anchor.y+12.0+IceTunnelModule.LENGTH/2.0,0.0)
			var ceiling := space.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP*2,center+Vector3.UP*30,2))
			var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP*30,center+Vector3.UP*2,2))
			check("hollow tunnel has real underside and outer roof collision",not ceiling.is_empty() and not roof.is_empty() and ceiling.collider.name=="IceTunnel_9_0" and roof.collider==ceiling.collider and ceiling.position.y-center.y>8.0 and roof.position.y-ceiling.position.y>0.8)
			print("TUNNEL collision ceiling=",ceiling.get("position")," roof=",roof.get("position"))

		# The unbanked tunnel floor is intentionally walkable, slower than carving.
		await ride(play,lane,0.0,2100 if route.course_id=="ice-tunnel" else 1200)
		await ride(play,lane,0.8)
		await ride(play,lane,-0.8)
	check("movement audio mixer drains before exit",await FeedbackAudioLifetime.shutdown(self))
	print("DEFAULT TERRAIN SHOWCASES failures=",failures)
	quit(failures)

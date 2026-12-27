extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("_run")

func check(label: String,ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1

func _run() -> void:
	check("medal boundaries",PeakWorldPlaytest.descent_medal(180.0)=="GOLD" and PeakWorldPlaytest.descent_medal(180.01)=="SILVER" and PeakWorldPlaytest.descent_medal(210.01)=="BRONZE" and PeakWorldPlaytest.descent_medal(260.01)=="FINISHER" and PeakWorldPlaytest.descent_medal(INF)=="UNRANKED")
	check("exactly ten kilometres by ten kilometres",PeakWorldDefinition.X_MAX-PeakWorldDefinition.X_MIN==10000.0 and PeakWorldDefinition.Z_MAX-PeakWorldDefinition.Z_MIN==10000.0)
	var data := PeakWorldDefinition.generate(2412).with_showcase().with_frozen_waves()
	var summit := PeakRangeTerrain.summit()
	var river_z := PeakRangeTerrain.river_z(summit.x)
	check("summit is over 1500m above frozen river",data.terrain_height(summit.x,summit.z)-data.terrain_height(summit.x,river_z)>1500)
	check("protected introductory fall line cannot be overwritten",data.create_course(777,Vector2(summit.x,-2000))==null)
	PeakWorldDefinition.working=data.copy_world()
	PeakWorldDefinition.summit_descent=true
	PeakWorldDefinition.roam_spawn=Vector3.INF
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	if play==null:
		check("summit scene loads",false)
		quit(1)
		return
	for i in range(60): await physics_frame
	check("actual player spawns grounded at summit",play.penguin.grounded and play.penguin.position.distance_to(summit)<2.0)
	var environment_node := play.get_node_or_null("LightingPreset/WorldEnvironment") as WorldEnvironment
	check("summit has a directional sun and a real gradient sky",environment_node != null and environment_node.environment.sky != null)
	var art := play.world.get_node_or_null("SurfAdventureScenery")
	check("summit, lookout and river camp are visible in the shared mountain",art != null and art.has_node("SummitSurfClub") and art.has_node("GlacierLookout") and art.has_node("RiverBaseCamp"))
	var trees := art.get_node_or_null("ForestTrunks") as MultiMeshInstance3D if art != null else null
	check("scenery uses batched sheltered forest meshes",trees != null and trees.multimesh.instance_count>0 and art.has_node("ForestSnowCaps"))
	if trees != null:
		print("SCENERY river_trees=",trees.multimesh.instance_count)
	check("new decorative landmarks introduce no extra collision bodies",art != null and art.find_children("*","CollisionObject3D",true,false).is_empty())
	var snow := PeakRangeTerrain.color(summit.x,summit.z,summit.y)
	var ice := PeakRangeTerrain.color(summit.x,river_z,PeakRangeTerrain.river_height(summit.x))
	check("river ice remains visually distinct from bright summit snow",snow.r>ice.r+0.25 and ice.g>ice.r+0.20)
	print("MESH chunks=%d triangles=%d build_ms=%d" % [play.world.chunk_count,play.world.triangle_count,play.world.build_ms])
	check("bounded terrain triangle count",play.world.triangle_count<650000 and play.world.chunk_count<200)
	var space := play.get_world_3d().direct_space_state
	var continuous := true
	for x in [-4999.3,-4200.3,-2000.3,-256.3,-255.7,0.3,255.7,256.3,1999.7,4999.3]:
		for z in [-4999.3,-3400.3,-127.7,-128.3,0.3,511.7,512.3,2000.3,2400.3,4999.3]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,3000,z),Vector3(x,-100,z),2))
			if hit.is_empty(): print("MISSING TERRAIN ",x,",",z)
			continuous=continuous and not hit.is_empty()
	check("full mountain limits and mixed-resolution seams are collidable",continuous)
	var peak := 0.0
	var furthest := play.penguin.position.z
	var surf_seen := false
	Input.action_press("move_forward")
	for tick in range(36000):
		await physics_frame
		var p := play.penguin.position
		peak=maxf(peak,play.penguin.velocity.length())
		furthest=maxf(furthest,p.z)
		surf_seen=surf_seen or play.penguin.movement_state==SurfMovementController.MovementState.SURF
		if tick%1200==0: print("DESCENT tick=%d pos=%s speed=%.2f grounded=%s" % [tick,p,play.penguin.velocity.length(),play.penguin.grounded])
		if play.river_reached or play.reset_count>0: break
	Input.action_release("move_forward")
	print("SUMMIT RUN peak=%.2f m/s time=%.2fs furthest=%.2f final=%s resets=%d" % [peak,play.descent_elapsed,furthest,play.penguin.position,play.reset_count])
	check("continuous actual input downhill travel exceeds 5km",play.penguin.position.z-summit.z>5000 and play.reset_count==0)
	check("real movement reaches river grounded at water elevation",play.river_reached and play.penguin.grounded and PeakRangeTerrain.river_reached(play.penguin.position))
	check("gravity produces downhill momentum",peak>15.0 and surf_seen)
	check("three ordered descent splits",play.descent_splits.size()==3 and play.descent_splits[0]<play.descent_splits[1] and play.descent_splits[1]<play.descent_splits[2])
	check("session best matches completed descent",is_equal_approx(play.descent_best,play.descent_elapsed))
	check("peak speed recorded",play.descent_peak_speed>15.0)
	var completed_time := play.descent_elapsed
	var arrival := play.penguin.position
	Input.action_press("move_forward")
	for i in range(120): await physics_frame
	Input.action_release("move_forward")
	check("player can keep sliding on the river after arrival",play.penguin.grounded and play.penguin.position.z>arrival.z+8.0 and play.reset_count==0 and play.penguin.surface_type=="ice")
	check("finish time freezes after river arrival",is_equal_approx(play.descent_elapsed,completed_time))
	play._reset(play.lane)
	check("restart returns to summit and clears goal",play.penguin.position.distance_to(summit)<2.0 and not play.river_reached)
	check("retry clears telemetry but retains session best",play.descent_splits.is_empty() and play.descent_peak_speed==0.0 and play.descent_elapsed==0.0 and is_equal_approx(play.descent_best,completed_time))
	check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("SUMMIT DESCENT failures=",failures)
	quit(failures)

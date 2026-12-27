extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("_run")

func check(title: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ")+title)
	if not ok: failures += 1

func _run() -> void:
	PeakWorldDefinition.working = PeakWorldDefinition.generate(2412).with_showcase().with_frozen_waves()
	PeakWorldDefinition.summit_descent = true
	PeakWorldPlaytest.force_responsive_loading = true
	change_scene_to_file("res://scenes/maps/peak_builder/playtest.tscn")
	await process_frame
	await process_frame
	var play := current_scene as PeakWorldPlaytest
	check("loader exists before world generation finishes",play != null and play.loading and is_instance_valid(play.loader))
	if play == null:
		quit(1)
		return
	var started := Time.get_ticks_msec()
	var frames := 0
	var last := 0.0
	var monotonic := true
	var stages := {}
	var max_gap := 0
	var frame_started := Time.get_ticks_msec()
	while play.loading:
		await process_frame
		var now := Time.get_ticks_msec()
		max_gap = maxi(max_gap,now-frame_started)
		frame_started = now
		frames += 1
		if is_instance_valid(play.loader):
			var value := play.loader.progress
			monotonic = monotonic and value >= last and value <= 1.0
			last = value
			stages[play.loader.stage_label.text] = true
		if now-started > 90000:
			check("responsive build completes before timeout",false)
			quit(1)
			return
	var cold_ms := Time.get_ticks_msec()-started
	print("LOADING cold_ms=%d frames=%d max_frame_gap_ms=%d stages=%d" % [cold_ms,frames,max_gap,stages.size()])
	check("generation yields multiple frames and reports real stages",frames>10 and stages.size()>=4 and monotonic and last>=0.97)
	check("gameplay starts only after transition",not play.loading and play.penguin.process_mode != Node.PROCESS_MODE_DISABLED)
	for i in range(60): await physics_frame
	check("player grounded at summit after responsive load",play.penguin.grounded and play.penguin.position.distance_to(PeakRangeTerrain.summit())<2.0)
	var chunks := play.world.chunk_count
	var triangles := play.world.triangle_count
	var warm := PeakWorldMesh.new()
	root.add_child(warm)
	started = Time.get_ticks_msec()
	await warm.build_responsive(play.data,PeakRangeTerrain.summit())
	print("LOADING warm_ms=%d chunks=%d triangles=%d" % [Time.get_ticks_msec()-started,warm.chunk_count,warm.triangle_count])
	check("warm cache preserves exact chunk and triangle counts",warm.cache_hit and warm.chunk_count==chunks and warm.triangle_count==triangles)
	warm.free()
	var changed := play.data.copy_world()
	changed.routes[0].modules[0].extra_drop += 0.25
	var edited := PeakWorldMesh.new()
	root.add_child(edited)
	await edited.build_responsive(changed,PeakRangeTerrain.summit())
	check("same-footprint geometry edit invalidates only its region",not edited.cache_hit and edited.reused_detail_regions>0)
	edited.free()
	PeakWorldPlaytest.force_responsive_loading = false
	check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("PEAK LOADING failures=",failures)
	quit(failures)

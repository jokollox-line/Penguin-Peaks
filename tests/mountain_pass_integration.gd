extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(message: String, condition: bool) -> void:
	print(("PASS: " if condition else "FAIL: ") + message)
	if not condition:
		failures += 1

func _ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func _run() -> void:
	var result := change_scene_to_file("res://scenes/maps/course_04_mountain_pass.tscn")
	_check("mountain pass loads", result == OK)
	await process_frame
	await process_frame
	var course := current_scene
	var penguin := course.get_node("Penguin") as SurfMovementController
	var runner := course.get_node("CourseRunner") as CourseRunner
	var animation := penguin.get_node("AnimationController") as PenguinAnimationController
	_check("penguin and runner exist", penguin != null and runner != null)
	await _ticks(45)
	_check("start pad catches player", penguin.is_on_floor() and penguin.global_position.y > 24)
	_check("start is flat", penguin.floor_normal.dot(Vector3.UP) > 0.90)
	_check("idle is active", animation.current_animation == "idle")
	var required := ["idle", "waddle", "waddle_backward", "jump_static", "jump_to_belly", "belly_slide", "falling", "recover_waddle"]
	for clip in required:
		_check("keyframed clip available: " + clip, animation.player.has_animation(clip) and animation.player.get_animation(clip).get_track_count() >= 7)
	Input.action_press("jump")
	await _ticks(4)
	Input.action_release("jump")
	_check("static jump animates without movement input", animation.current_animation == "jump_static")
	await _ticks(30)
	_check("airborne descent selects falling animation", animation.current_animation == "falling")
	await _ticks(35)
	Input.action_press("move_backward")
	await _ticks(12)
	_check("backward waddle", animation.current_animation == "waddle_backward")
	Input.action_release("move_backward")
	# Reset at start for an uninterrupted, keyboard-driven full descent.
	penguin.position = Vector3(0, 25, 12)
	penguin.reset_movement()
	await _ticks(40)
	Input.action_press("move_forward")
	await _ticks(14)
	Input.action_press("jump")
	await _ticks(3)
	Input.action_release("jump")
	_check("forward jump uses belly dive", animation.current_animation == "jump_to_belly")
	Input.action_release("move_forward")
	# Restart for an actual continuous start-to-finish run with no teleport.
	change_scene_to_file("res://scenes/maps/course_04_mountain_pass.tscn")
	await process_frame
	await process_frame
	course = current_scene
	penguin = course.get_node("Penguin") as SurfMovementController
	runner = course.get_node("CourseRunner") as CourseRunner
	await _ticks(45)
	Input.action_press("move_forward")
	var started := false
	var slide_seen := false
	var recover_seen := false
	for i in range(1200):
		await physics_frame
		if runner.run_state == CourseRunner.RunState.ACTIVE:
			started = true
		if penguin.get_node("AnimationController").current_animation == "belly_slide":
			slide_seen = true
		if penguin.get_node("AnimationController").current_animation == "recover_waddle":
			recover_seen = true
		if runner.run_state == CourseRunner.RunState.FINISHED:
			break
	Input.action_release("move_forward")
	_check("start trigger starts timing", started)
	_check("downhill route uses belly slide", slide_seen)
	_check("forward-only route reaches finish", runner.run_state == CourseRunner.RunState.FINISHED)
	print("final position=", penguin.global_position, " run state=", runner.run_state)
	_check("finish records positive elapsed time", runner.run_time > 0)
	var old_key := JSON.stringify([runner.current_course_id, runner.world_seed, runner.layout_revision, runner.course_def.version, runner.required_checkpoints, "surf-v1-preview-integrity2", Engine.physics_ticks_per_second])
	_check("old physics ghost/record key remains separate", runner.record_path() != "user://peak_record_" + old_key.sha256_text() + ".json")
	# With preserved momentum, a clean descent no longer has to stop mid-run.
	# Explicitly brake on the runout and observe the actual recovery animation.
	if runner.run_state == CourseRunner.RunState.FINISHED:
		Input.action_press("move_backward")
		for i in range(160):
			await physics_frame
			if not is_instance_valid(penguin):
				break
			if penguin.get_node("AnimationController").current_animation == "recover_waddle":
				recover_seen = true
				break
		Input.action_release("move_backward")
	_check("leaving slide recovers to upright", recover_seen)
	Input.action_press("restart")
	await process_frame
	Input.action_release("restart")
	await process_frame
	await process_frame
	_check("restart creates fresh course", current_scene != course)
	_check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("MOUNTAIN PASS INTEGRATION failures=", failures)
	quit(failures)

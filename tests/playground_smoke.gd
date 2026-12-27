extends SceneTree

var failures: int = 0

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
	var result := change_scene_to_file("res://scenes/maps/physics_lab.tscn")
	_check("playground loads", result == OK)
	await process_frame
	await process_frame
	var lab := current_scene
	var player := lab.get("penguin") as SurfMovementController
	_check("player exists", is_instance_valid(player))
	if player == null:
		quit(1)
		return
	await _ticks(45)
	_check("player settles on start platform", player.is_on_floor())
	_check("player not falling through collision", player.position.y > 8.0)
	_check("camera active", get_root().get_camera_3d() != null)
	var start := player.position
	Input.action_press("move_forward")
	await _ticks(90)
	Input.action_release("move_forward")
	_check("forward input moves player down course", player.position.z < start.z - 1.0)
	_check("positive speed", player.velocity.length() > 0.1)
	# Reset to flat snow away from ramps, then test jump.
	player.position = Vector3(20, 2, 0)
	player.reset_movement()
	await _ticks(45)
	_check("player lands on snow", player.is_on_floor())
	var before_jump := player.position.y
	Input.action_press("jump")
	await _ticks(4)
	Input.action_release("jump")
	_check("jump lifts player", player.position.y > before_jump + 0.05)
	# Place player above a banked surf ramp to check state and gravity-driven motion.
	player.position = Vector3(-7, 5, -16)
	player.reset_movement()
	var surf_seen := false
	for i in range(75):
		await physics_frame
		if player.movement_state == SurfMovementController.MovementState.SURF:
			surf_seen = true
	_check("banked ice enters surf state", surf_seen)
	# R resets the selected physics station in place; pause Restart reloads the scene.
	Input.action_press("restart")
	await process_frame
	Input.action_release("restart")
	await process_frame
	await process_frame
	_check("restart retains selected lab", current_scene == lab)
	_check("restart returns to station", player.position.distance_to(Vector3(0, 9.5, 15)) < 1.0)
	_check("restart clears horizontal momentum", Vector2(player.velocity.x, player.velocity.z).length() < 0.1)
	var nav := lab.get_node("PlaytestNavigation") as PlaytestNavigation
	var old_id := lab.get_instance_id()
	nav._pause()
	nav._restart()
	await scene_changed
	_check("pause restart creates fresh lab", is_instance_valid(current_scene) and current_scene.get_instance_id() != old_id)
	_check("pause restart unpauses tree", not paused)
	_check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("PLAYGROUND SMOKE failures=", failures)
	quit(failures)

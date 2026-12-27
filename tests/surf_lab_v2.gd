extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("_run")

func _check(message: String, condition: bool) -> void:
	print(("PASS: " if condition else "FAIL: ") + message)
	if not condition:
		failures += 1

func _run() -> void:
	change_scene_to_file("res://scenes/maps/surf_lab_v2.tscn")
	await process_frame
	await process_frame
	var lab := current_scene as SurfTransferLab
	if lab == null:
		_check("lab loads", false)
		quit(1)
		return
	var player := lab.penguin
	for i in range(50):
		await physics_frame
	_check("player settles on start from rest", player.grounded and player.velocity.length() < 0.1)
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(Vector3(0, 20, -40), Vector3(0, -20, -40), 2)
	_check("gap has no hidden collision", space.intersect_ray(query).is_empty())
	var surf_ticks := 0
	var air_ticks := 0
	var maximum_speed := 0.0
	var catch_surf_ticks := 0
	var crossed := false
	var caught := false
	var takeoff_speed := 0.0
	var catch_speed := 0.0
	Input.action_press("move_forward")
	for tick in range(1000):
		await physics_frame
		var p := player.position
		maximum_speed = maxf(maximum_speed, player.velocity.length())
		if tick % 60 == 0:
			print("TRACE %d pos=%s vel=%s state=%s" % [tick, p, player.velocity, player.movement_state])
		if lab.resets > 0:
			break
		if player.movement_state == SurfMovementController.MovementState.SURF and p.z > lab.GAP_START:
			surf_ticks += 1
		if p.z < lab.GAP_START and p.z > lab.GAP_END and not player.grounded:
			if air_ticks == 0:
				takeoff_speed = player.velocity.length()
			air_ticks += 1
		if air_ticks > 0 and p.z <= lab.GAP_END:
			crossed = true
		if crossed and player.movement_state == SurfMovementController.MovementState.SURF:
			catch_surf_ticks += 1
		if crossed and player.grounded and not caught:
			caught = true
			catch_speed = player.velocity.length()
		if lab.completed:
			break
	Input.action_release("move_forward")
	print("MEASURED surf_ticks=%d gap_air_ticks=%d peak=%.2f takeoff=%.2f catch=%.2f resets=%d" % [surf_ticks, air_ticks, maximum_speed, takeoff_speed, catch_speed, lab.resets])
	_check("real bank surfing sustained before launch", surf_ticks >= 20)
	_check("airborne across physical gap", air_ticks >= 10 and crossed)
	_check("catch preserves meaningful velocity", caught and catch_speed >= takeoff_speed * 0.7)
	_check("second bank is ridden after the transfer", catch_surf_ticks >= 10)
	_check("whole transfer line completed without teleport or reset", lab.completed and lab.resets == 0)
	_check("momentum builds substantially above walking speed", maximum_speed > 10)
	lab.reset_run()
	_check("retry clears speed and completion", not lab.completed and player.velocity.is_zero_approx() and player.position == lab.START)
	# A second complete physical run exercises real airborne lateral input.
	# No movement velocity is assigned by the test. The gap itself is the trigger.
	for i in range(50):
		await physics_frame
	var resets_before := lab.resets
	var steered_frames := 0
	var lateral_velocity := 0.0
	Input.action_press("move_forward")
	for tick in range(1000):
		await physics_frame
		if lab.resets != resets_before or lab.completed:
			break
		if player.position.z < lab.GAP_START and player.position.z > lab.GAP_END and not player.grounded:
			Input.action_press("move_left")
			steered_frames += 1
			lateral_velocity = minf(lateral_velocity, player.velocity.x)
		else:
			Input.action_release("move_left")
	Input.action_release("move_left")
	Input.action_release("move_forward")
	_check("real air-strafe input produces lateral velocity", steered_frames >= 10 and lateral_velocity < -0.5)
	_check("steered transfer also completes without reset", lab.completed and lab.resets == resets_before)
	print("STEERING frames=%d lateral=%.2f m/s" % [steered_frames, lateral_velocity])
	_check("movement audio mixer drains before exit", await FeedbackAudioLifetime.shutdown(self))
	print("SURF LAB V2 failures=", failures)
	quit(failures)

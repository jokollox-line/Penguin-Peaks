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
	var result := change_scene_to_file("res://scenes/maps/course_04_mountain_pass.tscn")
	_check("mountain pass loads", result == OK)
	await process_frame
	await process_frame
	var course := current_scene
	_check("course root exists", course != null)

	var penguin: SurfMovementController = course.get_node_or_null("Penguin") as SurfMovementController
	_check("penguin exists", is_instance_valid(penguin))
	if penguin == null:
		quit(1)
		return

	# Confirm physics/gravity is running.
	var v_before := penguin.velocity
	await _ticks(10)
	var v_after := penguin.velocity
	_check("gravity applies downward velocity", v_after.y < v_before.y)

	# Place penguin directly on flat start pad after scene is loaded.
	penguin.global_position = Vector3(0, 14.55, -10)
	await _ticks(15)
	var floor_dot := penguin.floor_normal.dot(Vector3.UP)
	_check("start pad surface normal is flat (dot >= 0.90)", floor_dot >= 0.90)

	# Test jump on mild ramp (is_on_floor() works on ramps).
	penguin.global_position = Vector3(0, 11.0, -4)
	await _ticks(60)
	var ramp_dot := penguin.floor_normal.dot(Vector3.UP)
	_check("player on ramp surface", penguin.is_on_floor())
	_check("ramp normal dot UP > 0", ramp_dot > 0.0)

	var ramp_start_y := penguin.global_position.y
	Input.action_press("jump")
	await _ticks(6)
	Input.action_release("jump")
	_check("jump works on mild ramp", penguin.global_position.y > ramp_start_y + 0.05)

	# Test: Finish trigger exists and finish platform reachable.
	var finish_trigger: Area3D = course.get_node_or_null("FinishGate/FinishTrigger") as Area3D
	_check("finish trigger exists", finish_trigger != null)

	penguin.global_position = Vector3(0, 0.5, 20)
	await _ticks(60)
	_check("player can reach finish platform", penguin.global_position.distance_to(Vector3(0, 0.2, 20)) < 2.0)

	print("MOUNTAIN PASS INTEGRATION failures=", failures)
	quit(failures)

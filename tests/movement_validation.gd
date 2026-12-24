class_name MovementValidation extends Node

var failures: int = 0
var config: SurfPhysicsConfig
var ctrl: SurfMovementController

func _ready() -> void:
	config = load("res://resources/physics/surf_physics_config.tres")
	ctrl = SurfMovementController.new()
	ctrl.config = config

	_test_scenes_load()
	_test_air_acceleration()
	_test_air_speed_cap()
	_test_ground_friction()
	_test_surf_friction_lower()
	_test_project_onto_plane()
	_test_surface_gravity()
	_test_keep_on_surface()
	_test_momentum_preservation_surf()
	_test_restart_reset()
	_test_carve_energy()
	_test_neutral_air()
	_test_steep_ramp()
	_test_landing_projection()
	_test_carve_step_consistency()
	_test_competitive_integrity()

	ctrl.free()
	if failures == 0:
		print("MOVEMENT VALIDATION: ALL TESTS PASSED")
	else:
		print("MOVEMENT VALIDATION: %d FAILURES" % [failures])
	get_tree().quit(failures)

func _test_scenes_load() -> void:
	var scenes: Array = [
		"res://scenes/hub/main.tscn",
		"res://scenes/player/penguin.tscn",
		"res://scenes/maps/physics_lab.tscn",
		"res://tests/runner.tscn",
	]
	for path in scenes:
		var res: Resource = load(path)
		var ok: bool = res != null
		_check("scene loads: %s" % [path], ok)

func _check(name: String, condition: bool) -> void:
	if condition:
		print("PASS: %s" % [name])
	else:
		failures += 1
		print("FAIL: %s" % [name])

func _approx(a: float, b: float, tolerance: float = 0.01) -> bool:
	return abs(a - b) <= tolerance

func _test_air_acceleration() -> void:
	ctrl.velocity = Vector3.ZERO
	ctrl._apply_air_acceleration(Vector3(1, 0, 0), 1.0 / 60.0)
	_check("air acceleration moves in wish direction", ctrl.velocity.x > 0.0)

func _test_air_speed_cap() -> void:
	ctrl.velocity = Vector3(5000, 0, 0)
	ctrl._apply_air_acceleration(Vector3(1, 0, 0), 1.0 / 60.0)
	_check("air accel does not exceed max_air_speed along wishdir", ctrl.velocity.x <= 5000.0 + 0.01)

func _test_ground_friction() -> void:
	ctrl.velocity = Vector3(100, 0, 0)
	ctrl._apply_friction(config.ground_friction, 1.0 / 60.0)
	_check("ground friction reduces speed", ctrl.velocity.x < 100.0)

func _test_surf_friction_lower() -> void:
	_check("surf friction is lower than ground friction", config.surf_friction < config.ground_friction)

func _test_project_onto_plane() -> void:
	var v: Vector3 = Vector3(1, 1, 0)
	var normal: Vector3 = Vector3.UP
	var proj: Vector3 = ctrl._project_onto_plane(v, normal)
	_check("projection removes normal component", _approx(proj.y, 0.0))
	_check("projection preserves tangential component", _approx(proj.x, 1.0))

func _test_surface_gravity() -> void:
	ctrl.velocity = Vector3.ZERO
	var floor_n: Vector3 = Vector3(0, 1, 0)
	ctrl.floor_normal = floor_n
	ctrl._apply_surface_gravity(1.0 / 60.0)
	_check("flat ground surface gravity is zero", _approx(ctrl.velocity.y, 0.0))

	ctrl.velocity = Vector3.ZERO
	var slope_n: Vector3 = Vector3(0, 0.866, 0.5)
	ctrl.floor_normal = slope_n
	ctrl._apply_surface_gravity(1.0 / 60.0)
	_check("slope surface gravity pulls down along surface", ctrl.velocity.y < 0.0)

func _test_keep_on_surface() -> void:
	ctrl.velocity = Vector3(0, -50, 0)
	ctrl.floor_normal = Vector3.UP
	ctrl._keep_on_surface()
	_check("keep_on_surface removes into-surface velocity", _approx(ctrl.velocity.y, 0.0))

func _test_momentum_preservation_surf() -> void:
	ctrl.velocity = Vector3(1000, 0, 0)
	var before: float = ctrl.velocity.length()
	ctrl.floor_normal = Vector3.UP
	ctrl.surface_normal = Vector3.UP
	ctrl._apply_surf_acceleration(Vector3.ZERO, 1.0 / 60.0)
	if config.apply_friction_on_surf:
		ctrl._apply_friction(config.surf_friction, 1.0 / 60.0)
	var after: float = ctrl.velocity.length()
	_check("surf movement preserves momentum (low friction)", after > before * 0.99)

func _test_restart_reset() -> void:
	ctrl.velocity = Vector3(999, 999, 999)
	ctrl.reset_movement()
	_check("reset zeroes velocity", ctrl.velocity == Vector3.ZERO)

func _test_carve_energy() -> void:
	ctrl.velocity = Vector3(30, 0, 0)
	var before: float = ctrl.velocity.length()
	ctrl._carve(Vector3.FORWARD, Vector3.UP, 1.0 / 60.0)
	_check("carving preserves tangential speed", _approx(ctrl.velocity.length(), before))
	_check("carving turns toward input", ctrl.velocity.z < 0.0)

func _test_neutral_air() -> void:
	ctrl.velocity = Vector3(30, -4, 0)
	var before: Vector3 = ctrl.velocity
	ctrl._apply_air_acceleration(Vector3.ZERO, 1.0 / 60.0)
	_check("neutral air input preserves momentum", ctrl.velocity == before)

func _test_steep_ramp() -> void:
	_check("60 degree ramp is surfable", ctrl._is_surf_surface(Vector3(0, 0.5, 0.8660254)))
	_check("vertical wall is not surfable", not ctrl._is_surf_surface(Vector3.RIGHT))

func _test_landing_projection() -> void:
	var incoming: Vector3 = Vector3(30, -10, 0)
	var tangent: Vector3 = ctrl._project_onto_plane(incoming, Vector3.UP)
	_check("landing retains horizontal momentum", _approx(tangent.x, 30.0))
	_check("landing removes normal impact", _approx(tangent.y, 0.0))
	_check("landing cannot create energy", tangent.length() <= incoming.length())

func _test_carve_step_consistency() -> void:
	ctrl.velocity = Vector3(30, 0, 0)
	for i in range(60):
		ctrl._carve(Vector3.FORWARD, Vector3.UP, 1.0 / 60.0)
	var result_60: Vector3 = ctrl.velocity
	ctrl.velocity = Vector3(30, 0, 0)
	for i in range(120):
		ctrl._carve(Vector3.FORWARD, Vector3.UP, 1.0 / 120.0)
	_check("carving consistent across physics rates", ctrl.velocity.distance_to(result_60) < 0.02)

func _test_competitive_integrity() -> void:
	var runner := CourseRunner.new()
	runner.required_checkpoints = ["a", "b"]
	runner.run_state = CourseRunner.RunState.ACTIVE
	runner.register_checkpoint("b")
	_check("out of order checkpoint invalidates run", not runner.run_valid)
	_check("missing checkpoint prevents completion", not runner._route_complete())
	runner.run_valid = true
	runner.register_checkpoint("a")
	runner.register_checkpoint("a")
	runner.register_checkpoint("b")
	_check("ordered route completes", runner._route_complete() and runner.run_valid)
	_check("duplicate checkpoints ignored", runner.checkpoints_reached.size() == 2)
	_check("malformed replay rejected", not runner._valid_record({"time": 1.0, "samples": [[0.0], [1.0]]}))
	_check("valid replay accepted", runner._valid_record({"time": 1.0, "samples": [[0.0, 0.0, 0.0, 0.0], [1.0, 1.0, 0.0, 0.0]], "splits": {"a": 0.2, "b": 0.8}}))
	runner.free()

extends CoursePlay
## Generated practice and the fixed challenge use the existing course/timer flow.
var route: DeterministicCourseGenerator.Route
var ridge: RookieRidgeWorld
var restart_pending := false

func _ready() -> void:
	var seed_value := DeterministicCourseGenerator.selected_seed
	route = DeterministicCourseGenerator.generate(seed_value)
	ridge = RookieRidgeWorld.new()
	ridge.name = "RookieRidgeRange"
	add_child(ridge)
	ridge.build(route)
	# Do not mutate the cached resource or share the canonical course identity.
	runner.course_def = runner.course_def.duplicate() as CourseDefinition
	if DeterministicCourseGenerator.practice:
		runner.course_def.course_id = "practice_ridge_v1_%d" % seed_value
		runner.course_def.name = "Rookie Ridge · Practice %d" % seed_value
	else:
		runner.course_def.name = "Rookie Ridge · V1 / Seed %d" % seed_value
	penguin.position = route.sample(3.0,0.0) + Vector3.UP*0.75
	camera.position = penguin.position + Vector3(0,4,-7)
	runner.course_def.start_position = penguin.position
	super._ready()

func _physics_process(_delta: float) -> void:
	if restart_pending or ridge == null or runner.run_state == CourseRunner.RunState.FINISHED:
		return
	var p := penguin.position
	var left := route.sample(p.z, -1.0)
	var right := route.sample(p.z, 1.0)
	var center := route.sample(p.z,0.0)
	if p.x < left.x - 0.7 or p.x > right.x + 0.7 or p.z < -0.5 or p.z > ridge.finish_z+6.0 or p.y < center.y-3.0:
		restart_pending = true
		get_tree().call_deferred("reload_current_scene")

func _finished(course_id: String, time: float, medal: String) -> void:
	if DeterministicCourseGenerator.practice:
		status_label.text = "PRACTICE  %.2f s  ·  R retry same seed" % time
	else:
		super._finished(course_id,time,medal)

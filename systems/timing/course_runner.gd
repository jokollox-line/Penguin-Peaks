class_name CourseRunner extends Node

enum RunState { IDLE, ACTIVE, FINISHED, FAILED }

@export var course_definition_path: String = ""
@onready var course_def: CourseDefinition = _load_course_def()

var run_state: RunState = RunState.IDLE
var run_time: float = 0.0
var start_time: float = 0.0
var current_course_id: String = ""
var checkpoints_reached: Array = []
var run_valid: bool = true

signal run_started(course_id: String)
signal run_finished(course_id: String, time: float, medal: String)
signal run_failed(course_id: String, reason: String)
signal checkpoint_reached(course_id: String, checkpoint_id: String)
signal state_changed(new_state: RunState)

func _load_course_def() -> CourseDefinition:
	if course_definition_path == "":
		return null
	return load(course_definition_path) as CourseDefinition

func _ready() -> void:
	if course_def == null:
		push_error("CourseRunner: no CourseDefinition loaded. Set course_definition_path in the inspector.")

func start_run(course_definition: CourseDefinition) -> void:
	course_def = course_definition
	current_course_id = course_definition.course_id
	run_state = RunState.ACTIVE
	run_time = 0.0
	start_time = Time.get_ticks_msec() / 1000.0
	run_valid = course_definition.requires_interrupted_run
	checkpoints_reached = []
	state_changed.emit(RunState.ACTIVE)
	run_started.emit(current_course_id)
	_apply_course_tuning(course_definition)

func finish_run() -> void:
	if run_state != RunState.ACTIVE:
		return
	var finish_time: float = Time.get_ticks_msec() / 1000.0 - start_time
	run_time = finish_time
	var medal: String = course_def.get_medal_for_time(finish_time) if course_def != null else "None"
	run_state = RunState.FINISHED
	state_changed.emit(RunState.FINISHED)
	run_finished.emit(current_course_id, finish_time, medal)

func fail_run(reason: String) -> void:
	if run_state != RunState.ACTIVE:
		return
	run_state = RunState.FAILED
	state_changed.emit(RunState.FAILED)
	run_failed.emit(current_course_id, reason)

func reset_run() -> void:
	run_state = RunState.IDLE
	run_time = 0.0
	run_valid = true
	checkpoints_reached = []
	state_changed.emit(RunState.IDLE)
	_reset_course_tuning()

func register_checkpoint(checkpoint_id: String) -> void:
	if run_state != RunState.ACTIVE:
		return
	if not checkpoints_reached.has(checkpoint_id):
		checkpoints_reached.append(checkpoint_id)
		checkpoint_reached.emit(current_course_id, checkpoint_id)

func invalidate_run() -> void:
	run_valid = false

func get_run_time() -> float:
	if run_state == RunState.ACTIVE:
		return Time.get_ticks_msec() / 1000.0 - start_time
	return run_time

func _apply_course_tuning(def: CourseDefinition) -> void:
	var penguin: Node = get_node_or_null("../Penguin")
	if penguin is SurfMovementController:
		penguin.apply_course_air_tuning(def.air_speed_multiplier, def.air_accel_multiplier)

func _reset_course_tuning() -> void:
	var penguin: Node = get_node_or_null("../Penguin")
	if penguin is SurfMovementController:
		penguin.reset_air_tuning()

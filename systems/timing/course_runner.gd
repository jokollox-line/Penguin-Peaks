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
# Physics rules changed: retain old record files without comparing unlike runs.
const PHYSICS_VERSION: String = "surf-v2-tangent-momentum1"
@export var required_checkpoints: Array[String] = []
var invalid_reason: String = ""
var active_record_path: String = ""
const MAX_SAMPLES: int = 36000
@export var world_seed: String = "handcrafted"
@export var layout_revision: String = "1"
var splits: Dictionary = {}
var best_record: Dictionary = {}
var samples: Array = []
var peak_speed: float = 0.0
var sample_clock: float = 0.0
var ghost: Node3D
var ghost_index: int = 0
var personal_best: bool = false

func record_path() -> String:
	var key: String = JSON.stringify([current_course_id, world_seed, layout_revision, course_def.version if course_def != null else 0, required_checkpoints, PHYSICS_VERSION, Engine.physics_ticks_per_second])
	return "user://peak_record_" + key.sha256_text() + ".json"

func _load_record() -> void:
	best_record = {}
	if FileAccess.file_exists(record_path()):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(record_path()))
		if parsed is Dictionary and _valid_record(parsed):
			best_record = parsed

func _save_record() -> void:
	var file := FileAccess.open(active_record_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(best_record))

func _make_ghost() -> void:
	if is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	ghost_index = 0
	if best_record.get("samples", []).size() < 2:
		return
	ghost = Node3D.new()
	var visual := preload("res://assets/characters/rookie/rookie_visuals.tscn").instantiate() as Node3D
	ghost.add_child(visual)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.85, 1.0, 0.42)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for child in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		mesh_instance.material_override = material
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in visual.find_children("*", "AnimationPlayer", true, false):
		var animation := child as AnimationPlayer
		if animation.has_animation("belly_slide"):
			animation.play("belly_slide")
	get_parent().add_child(ghost)
	_update_ghost()

func _update_ghost() -> void:
	if not is_instance_valid(ghost):
		return
	var frames: Array = best_record.get("samples", [])
	while ghost_index + 1 < frames.size() and float(frames[ghost_index + 1][0]) <= run_time:
		ghost_index += 1
	var a: Array = frames[ghost_index]
	var b: Array = frames[mini(ghost_index + 1, frames.size() - 1)]
	var weight: float = clampf((run_time - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
	ghost.global_position = Vector3(a[1], a[2], a[3]).lerp(Vector3(b[1], b[2], b[3]), weight)
	if a.size() >= 5 and b.size() >= 5:
		ghost.rotation.y = lerp_angle(float(a[4]), float(b[4]), weight)
	else:
		var direction := Vector3(b[1] - a[1], 0.0, b[3] - a[3])
		if direction.length_squared() > 0.001:
			ghost.rotation.y = atan2(-direction.x, -direction.z)
	ghost.visible = run_time <= float(frames.back()[0])

func _capture_sample() -> void:
	var penguin := get_node_or_null("../Penguin") as SurfMovementController
	if penguin == null:
		return
	peak_speed = maxf(peak_speed, penguin.velocity.length())
	if samples.size() >= MAX_SAMPLES:
		return
	var p: Vector3 = penguin.global_position
	var visual := penguin.get_node_or_null("Visuals/VisualsInstance") as Node3D
	var yaw: float = visual.global_rotation.y if visual != null else penguin.global_rotation.y
	samples.append([run_time, p.x, p.y, p.z, yaw])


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
	run_valid = true
	invalid_reason = ""
	active_record_path = record_path()
	checkpoints_reached = []
	splits = {}
	samples = []
	peak_speed = 0.0
	sample_clock = 0.0
	personal_best = false
	_load_record()
	_capture_sample()
	_make_ghost()
	state_changed.emit(RunState.ACTIVE)
	run_started.emit(current_course_id)
	_apply_course_tuning(course_definition)

func finish_run() -> void:
	if run_state != RunState.ACTIVE:
		return
	if not _route_complete():
		invalidate_run("missing checkpoints")
	if active_record_path != record_path():
		invalidate_run("course identity changed")
	if run_time <= 0.0 or samples.size() < 2:
		invalidate_run("insufficient recording")
	var finish_time: float = run_time
	run_time = finish_time
	var medal: String = course_def.get_medal_for_time(finish_time) if course_def != null and run_valid else "None"
	_capture_sample()
	personal_best = run_valid and samples.size() < MAX_SAMPLES and (best_record.is_empty() or finish_time < float(best_record.get("time", INF)))
	if personal_best:
		best_record = {"time": finish_time, "splits": splits.duplicate(), "samples": samples.duplicate(), "peak_speed": peak_speed}
		_save_record()
	if is_instance_valid(ghost):
		ghost.hide()
	run_state = RunState.FINISHED
	state_changed.emit(RunState.FINISHED)
	run_finished.emit(current_course_id, finish_time, medal)

func fail_run(reason: String) -> void:
	if run_state != RunState.ACTIVE:
		return
	if is_instance_valid(ghost):
		ghost.hide()
	run_state = RunState.FAILED
	state_changed.emit(RunState.FAILED)
	run_failed.emit(current_course_id, reason)

func reset_run() -> void:
	run_state = RunState.IDLE
	run_time = 0.0
	run_valid = true
	checkpoints_reached = []
	if is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	state_changed.emit(RunState.IDLE)
	_reset_course_tuning()

func register_checkpoint(checkpoint_id: String) -> void:
	if run_state != RunState.ACTIVE:
		return
	if required_checkpoints.has(checkpoint_id) and not checkpoints_reached.has(checkpoint_id):
		var expected: int = 0
		for id in required_checkpoints:
			if checkpoints_reached.has(id):
				expected += 1
		if expected >= required_checkpoints.size() or required_checkpoints[expected] != checkpoint_id:
			invalidate_run("checkpoint out of order")
			return
	if not checkpoints_reached.has(checkpoint_id):
		checkpoints_reached.append(checkpoint_id)
		splits[checkpoint_id] = run_time
		checkpoint_reached.emit(current_course_id, checkpoint_id)

func invalidate_run(reason: String = "invalidated") -> void:
	run_valid = false
	if invalid_reason.is_empty():
		invalid_reason = reason

func get_run_time() -> float:
	return run_time

func _physics_process(delta: float) -> void:
	if run_state == RunState.ACTIVE:
		run_time += delta
		sample_clock += delta
		var penguin := get_node_or_null("../Penguin") as SurfMovementController
		if penguin != null:
			peak_speed = maxf(peak_speed, penguin.velocity.length())
		if sample_clock >= 0.05:
			sample_clock = fmod(sample_clock, 0.05)
			_capture_sample()
		_update_ghost()

func _apply_course_tuning(def: CourseDefinition) -> void:
	var penguin: Node = get_node_or_null("../Penguin")
	if penguin is SurfMovementController:
		penguin.apply_course_air_tuning(def.air_speed_multiplier, def.air_accel_multiplier)

func _reset_course_tuning() -> void:
	var penguin: Node = get_node_or_null("../Penguin")
	if penguin is SurfMovementController:
		penguin.reset_air_tuning()

func _route_complete() -> bool:
	for id in required_checkpoints:
		if not checkpoints_reached.has(id):
			return false
	return true

func _valid_record(record: Dictionary) -> bool:
	var duration: Variant = record.get("time")
	if not (duration is float or duration is int) or not is_finite(float(duration)) or float(duration) <= 0.0:
		return false
	var frames: Variant = record.get("samples")
	if not frames is Array or frames.size() < 2 or frames.size() >= MAX_SAMPLES:
		return false
	var previous: float = -1.0
	for frame in frames:
		if not frame is Array or frame.size() < 4:
			return false
		for value in frame:
			if not (value is float or value is int) or not is_finite(float(value)):
				return false
		if float(frame[0]) < previous or float(frame[0]) > float(duration) + 0.001:
			return false
		previous = float(frame[0])
	var saved_splits: Variant = record.get("splits", {})
	if not saved_splits is Dictionary:
		return false
	for id in required_checkpoints:
		if not saved_splits.has(id):
			return false
	return true

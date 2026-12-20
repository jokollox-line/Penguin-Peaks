class_name CourseTrigger extends Area3D

enum TriggerType { START, FINISH, CHECKPOINT, OUT_OF_BOUNDS }

@export var trigger_type: TriggerType = TriggerType.START
@export var checkpoint_id: String = ""
@export var course_runner: CourseRunner
@export var visual_mesh: MeshInstance3D
@export var material_active: StandardMaterial3D
@export var material_inactive: StandardMaterial3D

signal trigger_activated(trigger_type: TriggerType, checkpoint_id: String)

func _ready() -> void:
	if course_runner == null:
		var parent_node := get_parent()
		while parent_node != null and course_runner == null:
			course_runner = parent_node.get_node_or_null("CourseRunner") as CourseRunner
			parent_node = parent_node.get_parent()
	if not body_entered.is_connected(_body_entered):
		body_entered.connect(_body_entered)

func _body_entered(body: Node) -> void:
	if not (body is SurfMovementController) or course_runner == null:
		return
	match trigger_type:
		TriggerType.START:
			_start_run()
		TriggerType.FINISH:
			if course_runner.run_state == CourseRunner.RunState.ACTIVE:
				course_runner.finish_run()
		TriggerType.CHECKPOINT:
			if course_runner.run_state == CourseRunner.RunState.ACTIVE:
				course_runner.register_checkpoint(checkpoint_id)
				_flash_visual()
		TriggerType.OUT_OF_BOUNDS:
			course_runner.fail_run("out_of_bounds")

func _start_run() -> void:
	if course_runner.run_state == CourseRunner.RunState.IDLE:
		if course_runner.course_def != null:
			course_runner.start_run(course_runner.course_def)

func course_definition_from_scene() -> CourseDefinition:
	var scene_path: String = get_tree().current_scene.scene_file_path
	var def: CourseDefinition = load("res://resources/courses/" + course_id_from_path(scene_path) + ".tres")
	return def

func course_id_from_path(path: String) -> String:
	var file: String = path.get_file()
	return file.get_basename()

func _flash_visual() -> void:
	if visual_mesh != null and material_active != null:
		var prev: StandardMaterial3D = visual_mesh.get_surface_material(0)
		visual_mesh.set_surface_material(0, material_active)
		await get_tree().create_timer(0.15).timeout
		if visual_mesh != null:
			visual_mesh.set_surface_material(0, prev)

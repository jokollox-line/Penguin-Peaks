@tool
class_name CourseDefinition extends Resource

@export var course_id: String = ""
@export var version: int = 1
@export var name: String = ""
@export var mountain: String = ""
@export var difficulty: String = ""
@export var description: String = ""
@export var scene_path: String = ""
@export var environment_preset: String = "res://assets/environments/lighting/sunny_alpine.tscn"
@export var start_position: Vector3 = Vector3.ZERO
@export var start_rotation: Vector3 = Vector3.ZERO
@export var par_bronze: float = 60.0
@export var par_silver: float = 45.0
@export var par_gold: float = 30.0
@export var par_platinum: float = 20.0
@export var target_completion_min: float = 30.0
@export var target_completion_max: float = 60.0
@export var out_of_bounds_y: float = -30.0
@export var requires_interrupted_run: bool = true
@export var air_speed_multiplier: float = 1.0
@export var air_accel_multiplier: float = 1.0
@export var practice_checkpoints: Array = []

func get_medal_for_time(time: float) -> String:
	if time <= par_platinum:
		return "Platinum"
	if time <= par_gold:
		return "Gold"
	if time <= par_silver:
		return "Silver"
	if time <= par_bronze:
		return "Bronze"
	return "None"

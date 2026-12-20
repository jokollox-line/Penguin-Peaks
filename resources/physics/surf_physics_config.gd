@tool
class_name SurfPhysicsConfig extends Resource

@export_category("Gravity")
@export var gravity: float = 9.8

@export_category("Ground Movement")
@export var ground_acceleration: float = 10.0
@export var ground_friction: float = 0.45
@export var max_ground_speed: float = 13.0
@export var flat_angle_threshold: float = 0.90

@export_category("Surf Movement")
@export var surf_friction: float = 0.02
@export var surf_angle_threshold: float = 0.85

@export_category("Air Movement")
@export var air_acceleration: float = 11.0
@export var max_air_speed: float = 22.0
@export var air_accel_limit: float = 6.0
@export var jump_velocity: float = 4.0

@export_category("Collision & Safety")
@export var ground_snap_distance: float = 0.15
@export var stop_speed: float = 0.04
@export var max_substeps: int = 1
@export var collision_safety_margin: float = 0.04
@export var apply_friction_on_surf: bool = false

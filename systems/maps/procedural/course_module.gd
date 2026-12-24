class_name ParametricCourseModule extends Resource
## All profiles share a 12 m seam, constant tangent and identical cross section.
@export var id: String
@export var family: String
@export var length_m: float
@export var extra_drop: float
@export var bank_delta: float
@export var width_delta: float
@export var lateral: float
@export var bias: float
@export var difficulty: int
@export var double_curve: bool

func sample(t: float, across: float) -> Vector3:
	t = clampf(t, 0.0, 1.0)
	var envelope := sin(PI * t) ** 2
	var ease := t * t * (3.0 - 2.0 * t)
	var bend := lateral * envelope
	if double_curve:
		bend *= cos(PI * t)
	var half_width := 6.0 + width_delta * envelope
	var bank := maxf(0.0, (absf(across) - 0.4) / 0.6)
	var rise := bank * (3.1 + (bank_delta + bias * across) * envelope)
	return Vector3(bend + across * half_width, -length_m * 0.16 * t - extra_drop * ease + rise, length_m * t)

func drop() -> float:
	return length_m * 0.16 + extra_drop

class_name PeakRoute extends Resource
## Stored route profile. Existing ParametricCourseModule supplies the shared seam geometry.
# Zero denotes an imported V1 route with unknown original independent seed.
@export var course_seed: int = 0
@export var modules: Array[ParametricCourseModule] = []

func length_m() -> float:
	var length := 12.0
	for module in modules:
		length += module.length_m
	return length + 12.0

func center_drop() -> float:
	var result := 0.0
	for module in modules:
		result += module.drop()
	return result

func sample(z: float, across: float) -> Vector3:
	var cursor := Vector3(0,0,12)
	var bank := 3.1 * maxf(0.0,(absf(across)-0.4)/0.6)
	if z < cursor.z:
		return Vector3(across*6.0,bank,z)
	for module in modules:
		if z <= cursor.z+module.length_m:
			return cursor + module.sample((z-cursor.z)/module.length_m,across)
		cursor += Vector3(0,-module.drop(),module.length_m)
	return Vector3(across*6.0,cursor.y+bank,z)

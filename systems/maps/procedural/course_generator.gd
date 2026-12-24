class_name DeterministicCourseGenerator extends RefCounted
## Versioned offline generator. Integer PRNG is independent of engine RNG state.
const VERSION := 1
const OFFICIAL_SEED := 2412
const MODULE_COUNT := 10
const START_Y := 86.0
const START_LENGTH := 12.0
const FINISH_LENGTH := 18.0
const MAX_SEED := 2147483646
static var selected_seed: int = OFFICIAL_SEED
static var practice: bool = false

class Route extends RefCounted:
	var modules: Array[ParametricCourseModule] = []
	var origins: Array[Vector3] = []
	var end: Vector3
	var seed: int
	var tier: int
	func identity() -> String:
		var ids := PackedStringArray()
		for module in modules:
			ids.append(module.id)
		return "v%d:%d:%d:%s" % [VERSION, seed, tier, ",".join(ids)]
	func sample(z: float, across: float) -> Vector3:
		if z < START_LENGTH:
			return Vector3(across * 6.0, START_Y + 3.1 * maxf(0.0, (absf(across) - 0.4) / 0.6), z)
		for index in range(modules.size()):
			var module := modules[index]
			var origin := origins[index]
			if z <= origin.z + module.length_m:
				return origin + module.sample((z-origin.z)/module.length_m, across)
		return Vector3(across * 6.0, end.y + 3.1 * maxf(0.0, (absf(across) - 0.4) / 0.6), z)

static func generate(seed_value: int, tier: int = 1) -> Route:
	var route := Route.new()
	route.seed = clampi(seed_value, 1, MAX_SEED)
	route.tier = clampi(tier, 1, 3)
	var rng := route.seed
	var pool: Array[ParametricCourseModule] = []
	for module in CourseModuleCatalog.all():
		if module.difficulty <= route.tier:
			pool.append(module)
	var cursor := Vector3(0, START_Y, START_LENGTH)
	var previous := ""
	for index in range(MODULE_COUNT):
		rng = (rng * 48271) % 2147483647
		var choices: Array[ParametricCourseModule] = []
		for module in pool:
			if module.id != previous and (index != 0 or module.family == "Glide") and (index != MODULE_COUNT-1 or module.family == "Glide"):
				choices.append(module)
		var picked := choices[rng % choices.size()]
		route.modules.append(picked)
		route.origins.append(cursor)
		cursor += Vector3(0, -picked.drop(), picked.length_m)
		previous = picked.id
	route.end = cursor
	return route

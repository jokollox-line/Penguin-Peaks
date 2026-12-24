class_name PeakWorldDefinition extends Resource
## The editor and runtime consume the same versioned, offline resource.
const VERSION := 1
const TEMPLATE_IDS := ["gentle_glide","wide_meadow","left_sweep","right_sweep",
	"baby_halfpipe","deep_halfpipe","little_dip","blue_chute","easy_slalom_left","crossbank_right"]
const SAVE_PATH := "user://peak_builder_world_v1.tres"
const LANE_X := [-64.0,0.0,64.0]
const X_MIN := -132.0
const X_MAX := 132.0
const Z_MIN := -28.0
const Z_MAX := 320.0
const MAX_MODULES := 7
@export var version: int = VERSION
@export var seed: int = 2412
@export var routes: Array[PeakRoute] = []
static var working: PeakWorldDefinition
static var play_route: int = 0

static func templates() -> Array[ParametricCourseModule]:
	var result: Array[ParametricCourseModule] = []
	for module in CourseModuleCatalog.all():
		if module.id in TEMPLATE_IDS:
			result.append(module)
	return result

static func generate(value: int) -> PeakWorldDefinition:
	var data := PeakWorldDefinition.new()
	data.seed = clampi(value,1,DeterministicCourseGenerator.MAX_SEED)
	var state := data.seed
	var pool := templates()
	for lane in range(3):
		var route := PeakRoute.new()
		for index in range(5):
			state = (state*48271)%2147483647
			var chosen := pool[state%pool.size()].duplicate() as ParametricCourseModule
			# Slight seeded variation, bounded to preserve the same seam.
			state = (state*48271)%2147483647
			chosen.length_m = clampf(chosen.length_m+float(state%5)-2.0,16.0,36.0)
			state = (state*48271)%2147483647
			chosen.extra_drop = clampf(chosen.extra_drop+float(state%7-3)*0.1,0.0,5.0)
			state = (state*48271)%2147483647
			chosen.bank_delta = clampf(chosen.bank_delta+float(state%5-2)*0.1,-1.5,2.5)
			state = (state*48271)%2147483647
			chosen.width_delta = clampf(chosen.width_delta+float(state%5-2)*0.1,-2.0,2.0)
			state = (state*48271)%2147483647
			if not is_zero_approx(chosen.lateral):
				chosen.lateral = clampf(chosen.lateral+float(state%5-2)*0.1,-5.0,5.0)
			state = (state*48271)%2147483647
			if not is_zero_approx(chosen.bias):
				chosen.bias = clampf(chosen.bias+float(state%3-1)*0.1,-1.5,1.5)
			route.modules.append(chosen)
		data.routes.append(route)
	return data

func copy_world() -> PeakWorldDefinition:
	var copy := PeakWorldDefinition.new()
	copy.version = version
	copy.seed = seed
	for route in routes:
		var duplicate_route := PeakRoute.new()
		for module in route.modules:
			duplicate_route.modules.append(module.duplicate() as ParametricCourseModule)
		copy.routes.append(duplicate_route)
	return copy

func validate() -> String:
	if version != VERSION or seed < 1 or seed > DeterministicCourseGenerator.MAX_SEED or routes.size() != 3:
		return "Unsupported world version, seed or route count."
	for route in routes:
		if route == null or route.modules.is_empty() or route.modules.size() > MAX_MODULES:
			return "Each route needs 1–7 modules."
		for m in route.modules:
			if m == null or not m.id in TEMPLATE_IDS:
				return "Unknown module template."
			if not is_finite(m.length_m) or not is_finite(m.extra_drop) or not is_finite(m.bank_delta) or not is_finite(m.width_delta) or not is_finite(m.lateral) or not is_finite(m.bias):
				return "All parameters must be finite."
			if m.length_m < 16 or m.length_m > 36 or m.length_m != floorf(m.length_m) or m.extra_drop < 0 or m.extra_drop > 5 or m.bank_delta < -1.5 or m.bank_delta > 2.5 or m.width_delta < -2 or m.width_delta > 2 or absf(m.lateral) > 5 or absf(m.bias) > 1.5:
				return "Module parameters exceed V1 safety bounds."
	return ""

func fingerprint() -> String:
	var data: Array = [version,seed]
	for route in routes:
		var items: Array = []
		for m in route.modules:
			items.append([m.id,m.family,m.length_m,m.extra_drop,m.bank_delta,m.width_delta,m.lateral,m.bias,m.difficulty,m.double_curve])
		data.append(items)
	return JSON.stringify(data).sha256_text()

func save_world(path: String = SAVE_PATH) -> Error:
	if not validate().is_empty():
		return ERR_INVALID_DATA
	return ResourceSaver.save(self,path)

static func load_world(path: String = SAVE_PATH) -> PeakWorldDefinition:
	if not FileAccess.file_exists(path):
		return null
	var data := ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as PeakWorldDefinition
	if data == null or not data.validate().is_empty():
		return null
	return data

## Mountain-first heightfield. Shared summit shoulder and valley provide traversable connections.
func terrain_height(x: float,z: float) -> float:
	var phase := float(seed%997)/997.0*TAU
	var downhill := 76.0 - clampf(z,0.0,280.0)*0.20
	var mountain := 13.0*sin(x*0.042+phase)*cos(z*0.014+phase) + 7.0*cos(x*0.071-z*0.021+phase)
	var edge := 22.0*smoothstep(85.0,132.0,absf(x))*(0.6+0.4*cos(z*0.032+phase))
	var envelope := smoothstep(-24.0,30.0,z)*(1.0-smoothstep(235.0,310.0,z))
	return downhill + (mountain+edge)*envelope

func route_point(lane: int,z: float,u: float) -> Vector3:
	var route := routes[lane]
	var x: float = LANE_X[lane]
	var base_y := terrain_height(x,0.0)
	var point := route.sample(clampf(z,0.0,route.length_m()),u)
	point.x += x
	point.y += base_y
	point.z = z
	# Fade into the common summit / valley so free roam never encounters a cliff at a gate.
	var strength := smoothstep(-24.0,0.0,z)*(1.0-smoothstep(route.length_m(),route.length_m()+36.0,z))
	point.y = lerpf(terrain_height(point.x,z),point.y,strength)
	return point

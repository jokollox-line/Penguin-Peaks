class_name PeakWorldDefinition extends Resource
## The editor and runtime consume the same versioned, offline resource.
const VERSION := 3
const MOUNTAIN_ID := "penguin-peaks"
const TERRAIN_SEED := 2412
const TEMPLATE_IDS := ["gentle_glide","wide_meadow","left_sweep","right_sweep",
	"baby_halfpipe","deep_halfpipe","little_dip","blue_chute","easy_slalom_left","crossbank_right"]
# Separate the hand-selected library from the frozen V1 seed pool. Existing
# seeds must produce exactly the same geometry after expanding the builder.
const EXTRA_TEMPLATE_IDS := ["fast_lane","left_carve","right_carve","open_halfpipe",
	"wide_bowl","long_drop","easy_slalom_right","crossbank_left"]
# These six exceed the generic editor's validated parameter envelope. Keep
# their exact catalogue geometry until arbitrary edits have traversal evidence.
const FIXED_TEMPLATE_IDS := ["snow_shelf","high_wall","steep_chute","avalanche_run","needle_left","needle_right"]
const ADVANCED_TEMPLATE_IDS := ["snow_shelf","narrow_shelf","ridge_spine","left_hook","right_hook",
	"ice_gully","high_wall","stepped_descent","steep_chute","avalanche_run","needle_left","needle_right"]
const TERRAIN_SHOWCASES := [
	["crown-carves",Vector2i(-108,0),["fast_lane","left_carve","right_carve","crossbank_left"]],
	["crystal-bowl",Vector2i(108,0),["open_halfpipe","wide_bowl","long_drop","easy_slalom_right"]],
	["ridge-needles",Vector2i(-224,0),["snow_shelf","narrow_shelf","ridge_spine","left_hook","right_hook","needle_left","right_sweep"]],
	["emperor-chutes",Vector2i(152,0),["ice_gully","high_wall","stepped_descent","steep_chute","avalanche_run","needle_right","baby_halfpipe"]],
	["ice-tunnel",Vector2i(196,0),["ice_tunnel","gentle_glide"]],
	["twin-glacier",Vector2i(196,180),["gentle_glide","glacier_transfer","gentle_glide","glacier_transfer","gentle_glide"]],
	["forked-glacier",Vector2i(-180,180),["glacier_fork"]],
]
const SAVE_PATH := "user://peak_builder_world_v3.tres"
const V2_SAVE_PATH := "user://peak_builder_world_v2.tres"
const LEGACY_SAVE_PATH := "user://peak_builder_world_v1.tres"
const LANE_X := [-64.0,0.0,64.0]
# The original build zone remains a stable piece of the new continuous world.
const CORE_X := 132.0
const CORE_Z_MIN := -28.0
const CORE_Z_MAX := 320.0
const LEGACY_REGION := Rect2i(-256,-128,512,640)
const X_MIN := -5000.0
const X_MAX := 5000.0
const Z_MIN := -5000.0
const Z_MAX := 5000.0
const TERRAIN_REVISION := 3
const LANDMARKS := [["Crown Peak", -180.0, -48.0], ["Emperor Summit", 180.0, -35.0],
	["Western Bowl", -178.0, 130.0], ["Eastern Ridge", 181.0, 145.0], ["Glacial Basin", 0.0, 420.0]]
const MAX_MODULES := 7
const MAX_COURSES := 24
@export var version: int = VERSION
@export var seed: int = 2412
@export var routes: Array[PeakRoute] = []
static var working: PeakWorldDefinition
static var play_route: int = 0
# Session UI mode; not persisted and never changes terrain data.
static var explore_map_only := false
static var summit_descent := false
# Session-only picked surface point. Infinity means use the selected course start.
static var roam_spawn: Vector3 = Vector3.INF

static func templates() -> Array[ParametricCourseModule]:
	var result: Array[ParametricCourseModule] = []
	for module in CourseModuleCatalog.all():
		if module.id in TEMPLATE_IDS:
			result.append(module)
	return result

static func builder_templates() -> Array[ParametricCourseModule]:
	var result := templates()
	result.append(ParametricCourseModule.transfer_template())
	result.append(IceTunnelModule.template())
	result.append(PeakJunctionProfile.template())
	for module in CourseModuleCatalog.all():
		if module.id in EXTRA_TEMPLATE_IDS:
			result.append(module)
	for module in CourseModuleCatalog.all():
		if module.id in ADVANCED_TEMPLATE_IDS:
			result.append(module)
	return result

static func fixed_template_matches(module: ParametricCourseModule) -> bool:
	for original in CourseModuleCatalog.all():
		if original.id==module.id:
			return module.length_m==original.length_m and module.extra_drop==original.extra_drop and module.bank_delta==original.bank_delta and module.width_delta==original.width_delta and module.lateral==original.lateral and module.bias==original.bias and module.double_curve==original.double_curve
	return false

static func generate(value: int) -> PeakWorldDefinition:
	var data := PeakWorldDefinition.new()
	data.seed = clampi(value,1,DeterministicCourseGenerator.MAX_SEED)
	# Bootstrap the same three routes and PRNG sequence used by V1.
	var state := data.seed
	for lane in range(3):
		var generated := _generate_route(state)
		var route := generated[0] as PeakRoute
		route.course_id = "summit-%02d" % (lane+1)
		route.anchor = Vector2i(int(LANE_X[lane]),0)
		data.routes.append(route)
		state = int(generated[1])
	return data

## A course seed is independent of the geography and every other course.
static func _generate_route(value: int) -> Array:
	var route := PeakRoute.new()
	route.course_seed = value
	var state := value
	var pool := templates()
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
	return [route,state]

## Explicit single-creator replacement of one selected test route.
## A new document is returned so the caller can validate, undo and save atomically.
func regenerate_route(lane: int,value: int) -> PeakWorldDefinition:
	if lane < 0 or lane >= routes.size() or value < 1 or value > DeterministicCourseGenerator.MAX_SEED or routes[lane].is_frozen_waves() or routes[lane].is_junction():
		return null
	var next := copy_world()
	var old := next.routes[lane]
	var replacement := _generate_at(value,old.anchor)
	if replacement == null:
		return null
	replacement.course_id = old.course_id
	next.routes[lane] = replacement
	return next if next.validate().is_empty() and next._finish_above_reset(lane) else null

## Seed alone always maps to the same location, independent of occupied courses.
## The domain allows the shortest legal profile plus approach/exit blends.
static func seed_anchor(value: int) -> Vector2i:
	var state := (value*48271)%2147483647
	var x_slots := int((X_MAX-X_MIN-2*PeakRoute.HALF_FOOTPRINT)/2.0)+1
	var x := int(X_MIN)+PeakRoute.HALF_FOOTPRINT+2*(state%x_slots)
	state = (state*48271)%2147483647
	var min_z := int(Z_MIN)+PeakRoute.APPROACH
	var max_z := int(Z_MAX)-PeakRoute.EXIT_BLEND-24-36 # start/finish pads and one full module
	var z := min_z+state%(max_z-min_z+1)
	return Vector2i(x,z)

static func _generate_at(value: int,anchor: Vector2i) -> PeakRoute:
	var route := _generate_route(value)[0] as PeakRoute
	route.anchor = anchor
	# Near the valley generate a shorter course, never clip a module or exit.
	while route.modules.size()>1 and route.footprint().end.y>int(Z_MAX):
		route.modules.pop_back()
	if route.footprint().end.y>int(Z_MAX):
		return null
	return route

## Append a route at its deterministic seed point or an explicitly picked world point.
## Occupied terrain is rejected, never silently shifted or replaced.
func create_course(value: int,location: Vector2 = Vector2.INF) -> PeakWorldDefinition:
	if value<1 or value>DeterministicCourseGenerator.MAX_SEED or routes.size()>=MAX_COURSES:
		return null
	if location!=Vector2.INF and (not location.is_finite() or location.x<X_MIN or location.x>X_MAX or location.y<Z_MIN or location.y>Z_MAX):
		return null
	var anchor := seed_anchor(value) if location==Vector2.INF else Vector2i(roundi(location.x/2.0)*2,roundi(location.y))
	var route := _generate_at(value,anchor)
	if route==null:
		return null
	route.course_id = "line-%d-%d-%d" % [value,anchor.x,anchor.y]
	var next := copy_world()
	next.routes.append(route)
	return next if next.validate().is_empty() and next._finish_above_reset(next.routes.size()-1) else null

# Reject newly generated unfinishable lines; don't silently drop an old
# saved route just because it predates this placement guard.
func _finish_above_reset(lane: int) -> bool:
	var route := routes[lane]
	return route_point(lane,route.anchor.y+route.length_m()-4.0,0.0).y>=-9.0

## The proven transfer can be registered at any unused geographical pin.
## It stays fixed until variable-length jump validation is implemented.
func create_transfer_course(value: int,location: Vector2) -> PeakWorldDefinition:
	if value<1 or value>DeterministicCourseGenerator.MAX_SEED or not location.is_finite() or routes.size()>=MAX_COURSES:
		return null
	if location.x<X_MIN or location.x>X_MAX or location.y<Z_MIN or location.y>Z_MAX:
		return null
	var anchor := Vector2i(roundi(location.x/2.0)*2,roundi(location.y))
	var route := PeakRoute.new()
	route.course_seed = value
	route.course_id = "transfer-%d-%d-%d" % [value,anchor.x,anchor.y]
	route.anchor = anchor
	route.modules.append(ParametricCourseModule.transfer_template())
	var next := copy_world()
	next.routes.append(route)
	return next if next.validate().is_empty() else null

func with_showcase() -> PeakWorldDefinition:
	# Stable authored location on the western mountain; never replace any route.
	return create_transfer_course(2412,Vector2(-180,-8))

## Install the authored signature line only if its geographical footprint is
## unoccupied. Never replace or silently move user lines.
func with_frozen_waves() -> PeakWorldDefinition:
	if routes.size()>=MAX_COURSES:
		return null
	var next := copy_world()
	var route := PeakRoute.new()
	route.course_id=FrozenWavesProfile.ID
	route.anchor=FrozenWavesProfile.ANCHOR
	route.course_seed=TERRAIN_SEED
	route.modules.append(FrozenWavesProfile.module())
	next.routes.append(route)
	return next if next.validate().is_empty() else null

func _with_default_waves() -> PeakWorldDefinition:
	if routes.any(func(route): return route.is_frozen_waves()):
		return self
	var next := with_frozen_waves()
	return next if next!=null else self

## Add named local lines to the same mountain, preserving occupied and edited
## routes. Stable IDs make this idempotent on a saved world.
func with_terrain_showcases() -> PeakWorldDefinition:
	var result := self
	for entry in TERRAIN_SHOWCASES:
		var id: String = entry[0]
		if result.routes.size()>=MAX_COURSES or result.routes.any(func(route): return route.course_id==id):
			continue
		var route := PeakRoute.new()
		route.course_id = id
		route.course_seed = TERRAIN_SEED
		route.anchor = entry[1]
		for module_id in entry[2]:
			for module in builder_templates():
				if module.id==module_id:
					route.modules.append(module)
					break
		if route.modules.size()!=entry[2].size():
			continue
		var next := result.copy_world()
		next.routes.append(route)
		if next.validate().is_empty() and next._finish_above_reset(next.routes.size()-1):
			result = next
	return result

## Explicit, non-destructive edit. No arbitrary topology or footprint changes.
func sculpt_junction(lane: int,offsets: Vector3) -> PeakWorldDefinition:
	if lane<0 or lane>=routes.size() or not routes[lane].is_junction() or not PeakJunctionProfile.valid_sculpt(offsets):
		return null
	var next := copy_world()
	next.routes[lane].junction_sculpt=offsets
	return next if next.validate().is_empty() else null

func copy_world() -> PeakWorldDefinition:
	var copy := PeakWorldDefinition.new()
	copy.version = version
	copy.seed = seed
	for route in routes:
		var duplicate_route := PeakRoute.new()
		duplicate_route.course_seed = route.course_seed
		duplicate_route.course_id = route.course_id
		duplicate_route.anchor = route.anchor
		duplicate_route.junction_sculpt = route.junction_sculpt
		for module in route.modules:
			duplicate_route.modules.append(module.duplicate() as ParametricCourseModule)
		copy.routes.append(duplicate_route)
	return copy

func validate() -> String:
	if version != VERSION or seed < 1 or seed > DeterministicCourseGenerator.MAX_SEED or routes.size() < 3 or routes.size() > MAX_COURSES:
		return "Unsupported world version, seed or route count."
	var ids := {}
	var footprints: Array[Rect2i] = []
	for route in routes:
		if route == null or route.modules.is_empty() or route.modules.size() > MAX_MODULES:
			return "Each route needs 1–7 modules."
		if route.course_seed < 0 or route.course_seed > DeterministicCourseGenerator.MAX_SEED:
			return "Invalid course seed."
		if not PeakJunctionProfile.valid_sculpt(route.junction_sculpt) or (not route.is_junction() and route.junction_sculpt!=Vector3.ZERO):
			return "Only bounded quarter-metre fork sculpting is supported."
		if route.course_id==FrozenWavesProfile.ID and not route.is_frozen_waves():
			return "Frozen Waves is an authored signature line, not a replaceable test module."
		for m in route.modules:
			if m == null:
				return "Unknown module template."
			if m.id==FrozenWavesProfile.MODULE_ID:
				if not route.is_frozen_waves() or route.course_id!=FrozenWavesProfile.ID or route.anchor!=FrozenWavesProfile.ANCHOR or m.length_m!=FrozenWavesProfile.LENGTH-24 or m.extra_drop!=0 or m.bank_delta!=0 or m.width_delta!=0 or m.lateral!=0 or m.bias!=0 or m.double_curve:
					return "Frozen Waves uses a fixed, tested mountain profile."
				continue
			if m.is_transfer():
				if m.length_m!=ParametricCourseModule.TRANSFER_LENGTH or m.extra_drop!=0.0 or m.bank_delta!=0.0 or m.width_delta!=0.0 or m.lateral!=0.0 or m.bias!=0.0 or m.double_curve:
					return "Glacier Transfer uses fixed 82m launch and landing geometry."
				continue
			if m.id==PeakJunctionProfile.ID:
				if not route.is_junction() or not PeakJunctionProfile.matches(m):
					return "Glacier Fork uses one fixed split-and-merge module."
				continue
			if m.id==IceTunnelModule.ID:
				if not IceTunnelModule.matches(m):
					return "Ice Tunnel uses fixed clearance and geometry."
				continue
			if m.id in FIXED_TEMPLATE_IDS:
				if not fixed_template_matches(m):
					return "Advanced module uses fixed, traversal-tested geometry."
				continue
			if not m.id in TEMPLATE_IDS and not m.id in EXTRA_TEMPLATE_IDS and not m.id in ADVANCED_TEMPLATE_IDS:
				return "Unknown module template."
			if not is_finite(m.length_m) or not is_finite(m.extra_drop) or not is_finite(m.bank_delta) or not is_finite(m.width_delta) or not is_finite(m.lateral) or not is_finite(m.bias):
				return "All parameters must be finite."
			if m.length_m < 16 or m.length_m > 36 or m.length_m != floorf(m.length_m) or m.extra_drop < 0 or m.extra_drop > 5 or m.bank_delta < -1.5 or m.bank_delta > 2.5 or m.width_delta < -2 or m.width_delta > 2 or absf(m.lateral) > 5 or absf(m.bias) > 1.5:
				return "Module parameters exceed V1 safety bounds."
		# Only the proven level connector is admitted to composite transfers.
		# Do not silently allow arbitrary edited approaches to a mandatory jump.
		if route.transfer_starts().size()>0 and not route.is_transfer():
			if route.transfer_starts().size()>2:
				return "Combined routes currently support at most two Glacier Transfers."
			var previous_transfer := false
			for module in route.modules:
				if module.is_transfer():
					if previous_transfer:
						return "Separate transfers with a canonical Gentle Glide connector."
					previous_transfer=true
				elif module.id!="gentle_glide" or not fixed_template_matches(module):
					return "Composite Glacier Transfer routes currently use exact Gentle Glide connectors."
				else:
					previous_transfer=false
		if route.course_id.is_empty() or ids.has(route.course_id):
			return "Course identities must be unique."
		ids[route.course_id]=true
		var area := route.footprint()
		# Keep the introductory summit fall line clear of newly carved tracks.
		var descent := Rect2i(int(PeakRangeTerrain.SUMMIT_X)-40,int(PeakRangeTerrain.SUMMIT_Z)-24,80,6000)
		if area.intersects(descent):
			return "Course overlaps the protected summit-to-river fall line. Pick a nearby slope."
		if route.anchor.x%2!=0 or area.position.x<int(X_MIN) or area.end.x>int(X_MAX) or area.position.y<int(Z_MIN) or area.end.y>int(Z_MAX):
			return "Course footprint is outside the mountain."
		for other in footprints:
			if area.intersects(other):
				return "Course terrain overlaps an existing course. Pick an unused location."
		footprints.append(area)
	for lane in range(routes.size()):
		if (routes[lane].is_junction() or (not routes[lane].is_transfer() and not routes[lane].transfer_starts().is_empty())) and not _finish_above_reset(lane):
			return "Fixed technical route finish is below the recovery boundary."
	return ""

## Geometry revision independent of registry order, other courses and seed
## labels. Include the canonical terrain and the actual local anchor height.
## Bump the profile/terrain revision when authored sampling rules change.
func route_geometry_revision(lane: int,include_sculpt: bool = true) -> String:
	var route:=routes[lane]
	var items:Array=[MOUNTAIN_ID,TERRAIN_SEED,TERRAIN_REVISION,"course-profile-v1",route.anchor.x,route.anchor.y,terrain_height(route.anchor.x,route.anchor.y)]
	for m in route.modules:
		items.append([m.id,m.length_m,m.extra_drop,m.bank_delta,m.width_delta,m.lateral,m.bias,m.double_curve])
	if include_sculpt and route.junction_sculpt!=Vector3.ZERO:
		items.append(["bounded-sculpt-v1",route.junction_sculpt.x,route.junction_sculpt.y,route.junction_sculpt.z])
	return JSON.stringify(items).sha256_text()

func fingerprint() -> String:
	var data: Array = [version,MOUNTAIN_ID,TERRAIN_SEED,TERRAIN_REVISION,seed]
	for route in routes:
		var items: Array = [route.course_id,route.course_seed,route.anchor.x,route.anchor.y]
		for m in route.modules:
			items.append([m.id,m.family,m.length_m,m.extra_drop,m.bank_delta,m.width_delta,m.lateral,m.bias,m.difficulty,m.double_curve])
		if route.junction_sculpt!=Vector3.ZERO:
			items.append(["bounded-sculpt-v1",route.junction_sculpt.x,route.junction_sculpt.y,route.junction_sculpt.z])
		data.append(items)
	return JSON.stringify(data).sha256_text()

func save_world(path: String = SAVE_PATH) -> Error:
	if not validate().is_empty():
		return ERR_INVALID_DATA
	return ResourceSaver.save(self,path)

static func load_world(path: String = SAVE_PATH) -> PeakWorldDefinition:
	if path == SAVE_PATH and not FileAccess.file_exists(path):
		path = V2_SAVE_PATH if FileAccess.file_exists(V2_SAVE_PATH) else LEGACY_SAVE_PATH
	if not FileAccess.file_exists(path):
		return null
	var data := ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as PeakWorldDefinition
	if data != null:
		# V2 stored explicit geographic course IDs and anchors. Upgrade its
		# version without resetting any named route, including 4+ route worlds.
		var no_ids := data.routes.size()==3 and data.routes.all(func(route): return route != null and route.course_id.is_empty())
		if data.version in [1,2,VERSION] and no_ids:
			for i in range(3):
				data.routes[i].course_id = "summit-%02d" % (i+1)
				data.routes[i].anchor = Vector2i(int(LANE_X[i]),0)
			data.version=VERSION
		elif data.version==2 and data.routes.all(func(route): return route!=null and not route.course_id.is_empty()):
			data.version=VERSION
	if data == null or not data.validate().is_empty():
		return null
	return data

## All entry points reopen the same saved world, or the canonical default if none exists.
static func current_world() -> PeakWorldDefinition:
	if working != null:
		return working.copy_world()
	var saved := load_world()
	if saved != null:
		return saved._with_default_waves().with_terrain_showcases()
	var fresh := generate(TERRAIN_SEED)
	var showcase := fresh.with_showcase()
	return (showcase if showcase != null else fresh)._with_default_waves().with_terrain_showcases()

## Mountain-first heightfield. Shared summit shoulder and valley provide traversable connections.
func terrain_height(x: float,z: float) -> float:
	# All V2 terrain and stored course anchors keep their exact elevations.
	var outside_legacy := maxf(maxf(absf(x)-256.0,-128.0-z),z-512.0)
	if outside_legacy<=0.0:
		return _alpine_v2_height(x,z)
	var broad := PeakRangeTerrain.height(x,z)+_landscape_displacement(x,z)
	if outside_legacy>=480.0:
		return broad
	return lerpf(_alpine_v2_height(x,z),broad,smoothstep(0.0,480.0,outside_legacy))

func _alpine_v2_height(x: float,z: float) -> float:
	var outside := maxf(maxf(absf(x)-CORE_X,CORE_Z_MIN-z),z-CORE_Z_MAX)
	if outside <= 0.0:
		return _core_height(x,z)
	# Smoothly join the exact original registry terrain to the surrounding
	# mountain massif. Compact ridges, two high cirques and a broad basin.
	var legacy := _core_height(x,z)
	var valley := 15.0 + 48.0*(1.0-smoothstep(-90.0,410.0,z))
	var west := 119.0*_massif(x,z,-180.0,-48.0,64.0,113.0)
	var east := 133.0*_massif(x,z,180.0,-35.0,69.0,104.0)
	var north := 45.0*_massif(x,z,-12.0,-110.0,99.0,38.0)
	var ridge := 55.0*_massif(x,z,196.0,145.0,53.0,97.0)
	var spur := 41.0*_massif(x,z,-201.0,171.0,49.0,106.0)
	var cirque := 19.0*_massif(x,z,-178.0,130.0,31.0,44.0)
	var detail := (3.2*sin(x*0.082+z*0.033)+1.4*sin(z*0.13-x*0.101))*smoothstep(20.0,75.0,valley+west+east+ridge+spur)
	var alpine := valley+west+east+north+ridge+spur-cirque+detail
	return lerpf(legacy,alpine,smoothstep(0.0,42.0,outside))

func _massif(x: float,z: float,cx: float,cz: float,rx: float,rz: float) -> float:
	var radius_squared := ((x-cx)/rx)**2+((z-cz)/rz)**2
	return exp(-radius_squared*1.6)

func _core_height(x: float,z: float) -> float:
	var phase := float(TERRAIN_SEED%997)/997.0*TAU
	var downhill := 76.0 - clampf(z,0.0,280.0)*0.20
	var mountain := 13.0*sin(x*0.042+phase)*cos(z*0.014+phase) + 7.0*cos(x*0.071-z*0.021+phase)
	var edge := 22.0*smoothstep(85.0,132.0,absf(x))*(0.6+0.4*cos(z*0.032+phase))
	var envelope := smoothstep(-24.0,30.0,z)*(1.0-smoothstep(235.0,310.0,z))
	return downhill + (mountain+edge)*envelope

func route_point(lane: int,z: float,u: float) -> Vector3:
	var route := routes[lane]
	if route.is_frozen_waves():
		return FrozenWavesProfile.point(z,u)
	var x := float(route.anchor.x)
	var local_z := z-float(route.anchor.y)
	var base_y := terrain_height(x,route.anchor.y)
	var point := route.sample(clampf(local_z,0.0,route.length_m()),u)
	point.x += x
	point.y += base_y
	point.z = z
	# Fade into the common summit / valley so free roam never encounters a cliff at a gate.
	var strength := smoothstep(-24.0,0.0,local_z)*(1.0-smoothstep(route.length_m(),route.length_m()+36.0,local_z))
	point.y = lerpf(terrain_height(point.x,z),point.y,strength)
	return point

# Deterministic signed height field, sampled by both render and collision.
# Protect the full glacier spine, river basin, and registered route footprints.
func _landscape_displacement(x: float,z: float) -> float:
	var mask := smoothstep(1500.0,2100.0,absf(x-PeakRangeTerrain.SUMMIT_X))
	mask *= smoothstep(650.0,1100.0,PeakRangeTerrain.river_distance(x,z))
	if mask<=0.0:
		return 0.0
	for route in routes:
		var area := route.footprint()
		var dx := maxf(maxf(float(area.position.x)-x,x-float(area.end.x)),0.0)
		var dz := maxf(maxf(float(area.position.y)-z,z-float(area.end.y)),0.0)
		mask *= smoothstep(160.0,480.0,Vector2(dx,dz).length())
		if mask<=0.0:
			return 0.0
	var ridge := 1.0-absf(sin(x*0.008+z*0.005+0.65*sin(z*0.003)))
	var erosion := sin(x*0.017-z*0.011+sin(z*0.007))
	var folds := sin(x*0.004+z*0.006)
	return mask*(18.0*(ridge-0.5)+5.0*erosion+9.0*folds)

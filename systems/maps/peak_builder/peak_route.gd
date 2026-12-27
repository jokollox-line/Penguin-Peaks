class_name PeakRoute extends Resource
## Stored route profile. Existing ParametricCourseModule supplies the shared seam geometry.
# Zero denotes an imported V1 route with unknown original independent seed.
@export var course_seed: int = 0
# Stable identity survives intentional edits to the course seed or modules.
@export var course_id: String = ""
# X is snapped to the 2m mesh lattice; Y is the downhill world Z coordinate in metres.
@export var anchor: Vector2i = Vector2i.ZERO
const HALF_FOOTPRINT := 20
const APPROACH := 24
const EXIT_BLEND := 36

func footprint() -> Rect2i:
	var half := FrozenWavesProfile.HALF_FOOTPRINT if is_frozen_waves() else HALF_FOOTPRINT
	return Rect2i(anchor.x-half,anchor.y-APPROACH,half*2,int(length_m())+APPROACH+EXIT_BLEND)
@export var modules: Array[ParametricCourseModule] = []
# Metres of bounded sculpting on the shared approach, left and right channel.
@export var junction_sculpt := Vector3.ZERO

func is_transfer() -> bool:
	return modules.size()==1 and modules[0].is_transfer()

# Absolute module offsets, shared by timing, signage and tests.
func transfer_starts() -> PackedFloat32Array:
	var starts := PackedFloat32Array()
	var cursor := float(anchor.y)+12.0
	for module in modules:
		if module.is_transfer():
			starts.append(cursor)
		cursor+=module.length_m
	return starts

func is_junction() -> bool:
	return modules.size()==1 and modules[0]!=null and modules[0].id==PeakJunctionProfile.ID

func is_frozen_waves() -> bool:
	return modules.size()==1 and modules[0]!=null and modules[0].id==FrozenWavesProfile.MODULE_ID

func is_terrain_showcase() -> bool:
	return course_id in ["crown-carves","crystal-bowl","ridge-needles","emperor-chutes","ice-tunnel","twin-glacier","forked-glacier"]

func display_name() -> String:
	if is_frozen_waves():
		return "Frozen Waves"
	if is_transfer():
		return "Glacier Transfer"
	if is_terrain_showcase():
		return course_id.replace("-"," ").capitalize()
	return course_id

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
			var point := cursor + module.sample((z-cursor.z)/module.length_m,across)
			if is_junction() and junction_sculpt!=Vector3.ZERO:
				point.y += PeakJunctionProfile.sculpt_height(z-cursor.z,across,junction_sculpt)
			return point
		cursor += Vector3(0,-module.drop(),module.length_m)
	return Vector3(across*6.0,cursor.y+bank,z)

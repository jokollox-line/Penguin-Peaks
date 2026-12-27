class_name ParametricCourseModule extends Resource
## Regular profiles share a 12 m seam. The authored transfer is a fixed,
## traversal-tested exception with a recessed ravine and matching end sections.
const TRANSFER_ID := "glacier_transfer"
const TRANSFER_LENGTH := 82.0
const GAP_START := 41.0
const GAP_END := 49.0
# z, center x, relative elevation, half-width, bank slope
const TRANSFER_ROWS := [
	[0.0,0.0,0.0,6.0,0.0], [5.0,0.0,0.0,10.0,0.0], [9.0,0.0,0.0,10.0,0.0],
	[11.0,0.0,-0.2,10.0,0.06], [13.0,0.0,-1.2,10.0,0.14],
	[16.0,0.0,-3.2,10.0,0.24], [20.0,0.0,-6.2,10.0,0.32],
	[24.0,1.0,-9.2,10.0,0.34], [28.0,1.0,-11.8,10.0,0.25],
	[32.0,0.0,-13.4,10.0,0.12], [35.0,0.0,-14.1,10.0,0.0],
	[38.0,0.0,-14.1,10.0,0.0], [41.0,0.0,-13.5,10.0,0.0],
	# Actual recessed gully, not a strip of painted snow at launch height.
	[42.0,0.0,-26.0,10.0,0.0], [48.0,-1.0,-26.0,14.0,0.0],
	[49.0,-1.0,-13.4,14.0,0.0], [53.0,-1.0,-13.8,14.0,-0.06],
	[58.0,-1.0,-17.2,14.0,-0.23], [63.0,0.0,-20.6,14.0,-0.30],
	[67.0,0.0,-23.4,14.0,-0.16], [71.0,0.0,-24.0,14.0,0.0],
	[77.0,0.0,-24.0,10.0,0.0], [82.0,0.0,-24.0,6.0,0.0]
]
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

static func transfer_template() -> ParametricCourseModule:
	var module := ParametricCourseModule.new()
	module.id = TRANSFER_ID
	module.family = "Transfer"
	module.length_m = TRANSFER_LENGTH
	module.difficulty = 2
	return module

func is_transfer() -> bool:
	return id == TRANSFER_ID

func sample(t: float, across: float) -> Vector3:
	if id==PeakJunctionProfile.ID:
		return PeakJunctionProfile.sample(clampf(t,0.0,1.0)*PeakJunctionProfile.LENGTH,across)
	if is_transfer():
		return _transfer_sample(clampf(t,0.0,1.0)*TRANSFER_LENGTH,across)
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

func _transfer_sample(z: float, across: float) -> Vector3:
	var a: Array = TRANSFER_ROWS[0]
	var b: Array = TRANSFER_ROWS[1]
	for i in range(TRANSFER_ROWS.size()-1):
		a = TRANSFER_ROWS[i]
		b = TRANSFER_ROWS[i+1]
		if z<=b[0]:
			break
	var t := clampf((z-float(a[0]))/(float(b[0])-float(a[0])),0.0,1.0)
	var x := lerpf(a[1],b[1],t)
	var y := lerpf(a[2],b[2],t)
	var width := lerpf(a[3],b[3],t)
	var bank := lerpf(a[4],b[4],t)
	# Blend the raised outer edges into the standard start and finish pads.
	var seam := 1.0-smoothstep(0.0,5.0,minf(z,TRANSFER_LENGTH-z))
	var edge := 3.1*maxf(0.0,(absf(across)-0.4)/0.6)*seam
	return Vector3(x+across*width,y+across*width*bank+edge,z)

func drop() -> float:
	if id==PeakJunctionProfile.ID: return PeakJunctionProfile.DROP
	return 24.0 if is_transfer() else length_m * 0.16 + extra_drop

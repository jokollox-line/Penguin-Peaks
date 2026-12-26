class_name FrozenWavesProfile extends RefCounted
## Fixed authored mountain line. A terrain-integrated, rideable surface, not
## scaled-up copies of small prefabs. Coordinates aligned to the macro grid.
const ID := "frozen-waves"
const MODULE_ID := "frozen_waves_signature"
const ANCHOR := Vector2i(-1800,-896)
const LENGTH := 3300
const HALF_FOOTPRINT := 120
const GAP_WIDTH := 10.0
const GAPS := [720.0,2050.0]
const GAP_DEPTH := 14.0
const HALF_WIDTH := 34.0
# Ordered timed checkpoints on opposite bank faces; free roam stays open.
const BANK_GATES := [[360.0,-22.0],[1680.0,22.0]]
const BANK_GATE_RADIUS := 10.0

static func module() -> ParametricCourseModule:
	var m := ParametricCourseModule.new()
	m.id=MODULE_ID
	m.family="Signature"
	m.length_m=LENGTH-24
	m.difficulty=3
	return m

static func center_x(local_z: float) -> float:
	var t := clampf(local_z,0.0,LENGTH)
	var envelope := smoothstep(30.0,160.0,t)*(1.0-smoothstep(LENGTH-180.0,LENGTH-40.0,t))
	return float(ANCHOR.x)+19.0*sin(t*TAU/550.0)*envelope

static func _height_at(t: float) -> float:
	return PeakRangeTerrain.height(ANCHOR.x,ANCHOR.y+t)

static func _longitudinal(t: float) -> float:
	var y := _height_at(t)
	if t<38.0:
		y=lerpf(_height_at(0.0),y,smoothstep(8.0,38.0,t))
	for gap in GAPS:
		var a: float=t-float(gap)
		if a< -36.0 or a>46.0:
			continue
		var lip := _height_at(float(gap))
		if a<= -12.0:
			return lerpf(_height_at(float(gap)-36.0),lip-1.5,(a+36.0)/24.0)
		if a<= -5.0:
			return lip-1.5
		if a<=0.0:
			return lerpf(lip-1.5,lip,(a+5.0)/5.0)
		if a<1.0:
			return lerpf(lip,lip-GAP_DEPTH,a)
		if a<=GAP_WIDTH-1.0:
			return lip-GAP_DEPTH
		if a<GAP_WIDTH:
			return lerpf(lip-GAP_DEPTH,lip-3.0,a-(GAP_WIDTH-1.0))
		if a<=18.0:
			return lerpf(lip-3.0,lip-4.0,(a-GAP_WIDTH)/(18.0-GAP_WIDTH))
		return lerpf(lip-4.0,_height_at(float(gap)+46.0),(a-18.0)/28.0)
	return y

static func point(z: float,u: float) -> Vector3:
	var t := clampf(z-float(ANCHOR.y),0.0,LENGTH)
	var envelope := smoothstep(14.0,80.0,t)*(1.0-smoothstep(LENGTH-165.0,LENGTH-25.0,t))
	# Keep launch/catch decks level across the channel; steep, alternating
	# frozen-wave faces resume beyond the gap approach.
	for gap in GAPS:
		envelope*=smoothstep(27.0,85.0,absf(t-float(gap)-GAP_WIDTH*0.5))
	var across := clampf(u,-1,1)
	var crossbank := 0.64*HALF_WIDTH*sin(t*TAU/370.0)
	var cup := 16.0*across*across + crossbank*across
	var x := center_x(t)+HALF_WIDTH*across
	var y := _longitudinal(t)+envelope*cup
	var strength := smoothstep(-24.0,0.0,z-float(ANCHOR.y))*(1.0-smoothstep(float(LENGTH),LENGTH+36.0,z-float(ANCHOR.y)))
	return Vector3(x,lerpf(PeakRangeTerrain.height(x,z),y,strength),z)

static func gap_launch_z(index: int) -> float:
	return float(ANCHOR.y)+float(GAPS[index])

static func gap_catch_z(index: int) -> float:
	return gap_launch_z(index)+GAP_WIDTH


static func bank_gate_z(index: int) -> float:
	return float(ANCHOR.y)+float(BANK_GATES[index][0])

static func bank_gate_x(index: int) -> float:
	return center_x(float(BANK_GATES[index][0]))+float(BANK_GATES[index][1])

class_name PeakJunctionProfile extends RefCounted
## A single physical heightfield splits into two banked channels and rejoins.
## Both race paths reference the same approach and exit, never duplicate mesh.
const ID := "glacier_fork"
const LENGTH := 112.0
const DROP := 33.92
const SHARED_GATE := 24.0
const CHOICE_GATE := 45.0
const BRANCH_GATE := 75.0
const MERGE_GATE := 100.0
const BRANCH_U := 0.5
const GATE_RADIUS := 3.0
const SAMPLE_COUNT := 21
const SCULPT_LIMIT := 0.5
const SCULPT_STEP := 0.25

static func valid_sculpt(offsets: Vector3) -> bool:
	if not offsets.is_finite(): return false
	for value in [offsets.x,offsets.y,offsets.z]:
		if absf(value)>SCULPT_LIMIT or value!=snappedf(value,SCULPT_STEP): return false
	return true

## Local support is strictly inside the owning segments; gate positions,
## channel divide and external seams do not move. Zero edit is exact V1.
static func sculpt_height(z: float,u: float,offsets: Vector3) -> float:
	var shared := smoothstep(2.0,11.0,z)*(1.0-smoothstep(11.0,20.0,z))
	var branch := smoothstep(48.0,60.0,z)*(1.0-smoothstep(60.0,72.0,z))
	var outer := 1.0-smoothstep(0.65,1.0,absf(u))
	var channel := smoothstep(0.1,0.5,absf(u))*outer
	return offsets.x*shared*outer + (offsets.y if u<0.0 else offsets.z)*branch*channel

static func template() -> ParametricCourseModule:
	var module := ParametricCourseModule.new()
	module.id=ID
	module.family="Junction"
	module.length_m=LENGTH
	module.difficulty=2
	return module

static func matches(module: ParametricCourseModule) -> bool:
	return module.length_m==LENGTH and module.extra_drop==0.0 and module.bank_delta==0.0 and module.width_delta==0.0 and module.lateral==0.0 and module.bias==0.0 and not module.double_curve

static func envelope(z: float) -> float:
	return smoothstep(10.0,36.0,z)*(1.0-smoothstep(80.0,104.0,z))

static func sample(z: float,u: float) -> Vector3:
	z=clampf(z,0.0,LENGTH)
	var t := z/LENGTH
	var split := envelope(z)
	var width := lerpf(6.0,14.0,split)
	var common_bank := 3.1*maxf(0.0,(absf(u)-0.4)/0.6)
	var twin_bank := 5.5*absf(2.0*absf(u)-1.0)
	var y := -LENGTH*0.16*t-16.0*smoothstep(0.0,1.0,t)
	return Vector3(u*width,y+lerpf(common_bank,twin_bank,split),z)

## Construct an immutable logical view from this route's actual geography.
## The two paths share the same approach and final surface IDs.
static func graph(data: PeakWorldDefinition,lane: int) -> PeakRouteGraph:
	var result := PeakRouteGraph.new()
	var route := data.routes[lane]
	var start := float(route.anchor.y)+12.0
	for entry in [["start",float(route.anchor.y)+3.0,0.0],["fork",start+SHARED_GATE,0.0],["left",start+CHOICE_GATE,-BRANCH_U],["right",start+CHOICE_GATE,BRANCH_U],["left_exit",start+BRANCH_GATE,-BRANCH_U],["right_exit",start+BRANCH_GATE,BRANCH_U],["merge",start+MERGE_GATE,0.0],["finish",float(route.anchor.y)+route.length_m()-4.0,0.0]]:
		result.add_node(entry[0],data.route_point(lane,entry[1],entry[2]))
	var revision:=data.route_geometry_revision(lane,false)
	for edge in [["shared","start","fork"],["left","fork","left"],["right","fork","right"],["left_exit","left","left_exit"],["right_exit","right","right_exit"],["left_merge","left_exit","merge"],["right_merge","right_exit","merge"],["finish","merge","finish"]]:
		var offset := 0.0
		match edge[0]:
			"shared": offset=route.junction_sculpt.x
			"left_exit": offset=route.junction_sculpt.y
			"right_exit": offset=route.junction_sculpt.z
		var segment_revision := revision if offset==0.0 else JSON.stringify([revision,"bounded-sculpt-v1",offset]).sha256_text()
		result.add_segment(edge[0],edge[1],edge[2],route.course_id+"/"+edge[0],segment_revision)
	var left: Array[String] = ["shared","left","left_exit","left_merge","finish"]
	var right: Array[String] = ["shared","right","right_exit","right_merge","finish"]
	result.register_race("left",left)
	result.register_race("right",right)
	return result

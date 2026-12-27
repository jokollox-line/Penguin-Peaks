class_name IceTunnelModule extends RefCounted
## Reusable hollow ice shell. The route floor remains the ordinary shared
## terrain mesh; this additional closed shell supports underside/roof contacts.
const ID := "ice_tunnel"
const LENGTH := 56.0
const PORTAL_INSET := 6.0
const ARCH_SEGMENTS := 16
const ICE := Color(0.19,0.64,0.76)
const SNOW := Color(0.83,0.94,0.97)

static func template() -> ParametricCourseModule:
	var module := ParametricCourseModule.new()
	module.id=ID
	module.family="Ice Tunnel"
	module.length_m=LENGTH
	module.width_delta=2.0
	module.bank_delta=1.0
	module.difficulty=2
	return module

static func matches(module: ParametricCourseModule) -> bool:
	return module.length_m==LENGTH and module.width_delta==2.0 and module.bank_delta==1.0 and module.extra_drop==0.0 and module.lateral==0.0 and module.bias==0.0 and not module.double_curve

static func _row(data: PeakWorldDefinition,lane: int,start: float,z: float,outer: bool) -> Array[Vector3]:
	var left := data.route_point(lane,z,-1.0)
	var right := data.route_point(lane,z,1.0)
	var phase := (z-start)/LENGTH
	var height := 13.0+1.5*sin(phase*PI)
	var row: Array[Vector3] = []
	for i in range(ARCH_SEGMENTS+1):
		var angle := PI*float(i)/ARCH_SEGMENTS
		var point := left.lerp(right,(1.0-cos(angle))*0.5)
		point.y+=height*sin(angle)-2.0
		if outer:
			point.x-=1.1*cos(angle)
			point.y+=1.1*sin(angle)
		row.append(point)
	return row

static func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color,flip: bool = false) -> void:
	st.set_color(color)
	var vertices := [a,c,b,a,d,c] if flip else [a,b,c,a,c,d]
	for v in vertices:
		st.add_vertex(v)

static func shell_mesh(data: PeakWorldDefinition,lane: int,start: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := _row(data,lane,start,start+PORTAL_INSET,false)
	var outer := _row(data,lane,start,start+PORTAL_INSET,true)
	for i in range(ARCH_SEGMENTS):
		_quad(st,inner[i],inner[i+1],outer[i+1],outer[i],ICE,true)
	for offset in range(int(PORTAL_INSET)+2,int(LENGTH-PORTAL_INSET)+1,2):
		var next_inner := _row(data,lane,start,start+offset,false)
		var next_outer := _row(data,lane,start,start+offset,true)
		for i in range(ARCH_SEGMENTS):
			var color := ICE.lightened(0.13+0.12*sin(float(i)*2.1+offset*0.13))
			_quad(st,inner[i],inner[i+1],next_inner[i+1],next_inner[i],color,true)
			_quad(st,outer[i],outer[i+1],next_outer[i+1],next_outer[i],SNOW)
		_quad(st,inner.front(),outer.front(),next_outer.front(),next_inner.front(),ICE,true)
		_quad(st,inner.back(),next_inner.back(),next_outer.back(),outer.back(),ICE,true)
		inner=next_inner
		outer=next_outer
	for i in range(ARCH_SEGMENTS):
		_quad(st,inner[i],outer[i],outer[i+1],inner[i+1],ICE,true)
	st.index()
	st.generate_normals()
	return st.commit()

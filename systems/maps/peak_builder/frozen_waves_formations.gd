class_name FrozenWavesFormations extends RefCounted
## Original solid glacier formations inside the protected Frozen Waves footprint.
## The shell meshes supplement the heightfield; the timed core stays unchanged.
const ARCH_START := 1080
const ARCH_END := 1216
const SHELF_START := 2300
const SHELF_END := 2780
# Choose the established downhill shelf rather than the nearby concave
# triangle seam that can trap a stationary capsule at the old 2370m spawn.
const SHELF_SPAWN := 2375
const CURL_START := 2440
const CURL_END := 2660
const ICE := Color(0.06,0.54,0.65)
const LIGHT_ICE := Color(0.40,0.80,0.85)
const SNOW := Color(0.93,0.97,0.95)

static func shelf_strength(z: float) -> float:
	var t := z-FrozenWavesProfile.ANCHOR.y
	return smoothstep(float(SHELF_START),SHELF_START+60.0,t)*(1.0-smoothstep(SHELF_END-75.0,float(SHELF_END),t))

# Fraction is measured from the exact profile edge to the fixed footprint
# boundary. These are the same six shoulder intervals as PeakWorldMesh.
static func shoulder_point(z: float, side: float, fraction: float) -> Vector3:
	var edge := FrozenWavesProfile.point(z,side)
	var outer_x := float(FrozenWavesProfile.ANCHOR.x)+side*FrozenWavesProfile.HALF_FOOTPRINT
	var x := lerpf(edge.x,outer_x,fraction)
	var y := PeakRangeTerrain.height(x,z)+(edge.y-PeakRangeTerrain.height(edge.x,z))*smoothstep(0.0,1.0,1.0-fraction)
	if side>0.0:
		y=shelf_height(z,fraction,y)
	return Vector3(x,y,z)

static func shelf_height(z: float, fraction: float, original_y: float) -> float:
	# Leave both footprint seams untouched. Form a shallow U on the shoulder
	# with stronger banks higher up; entry and exit blend into native terrain.
	if fraction<=0.0 or fraction>=1.0:
		return original_y
	var center_y := FrozenWavesProfile.point(z,0.0).y+15.0
	# On the outer side, stop rising at the curl root. Continuing the
	# heightfield bank outward would bury the inner face of the solid wave.
	var across := fraction-0.5
	if across>1.0/6.0:
		across=1.0/6.0
	var cup := 340.0*across*across
	return lerpf(original_y,center_y+cup,shelf_strength(z)*smoothstep(0.0,0.18,minf(fraction,1.0-fraction)))

static func shelf_spawn() -> Vector3:
	return shoulder_point(FrozenWavesProfile.ANCHOR.y+SHELF_SPAWN,1.0,0.5)

static func shelf_center(z: float) -> Vector3:
	return shoulder_point(z,1.0,0.5)

static func _arch_row(local_z: float, outer: bool) -> Array[Vector3]:
	var z := float(FrozenWavesProfile.ANCHOR.y)+local_z
	var left := shoulder_point(z,-1.0,1.0/3.0)
	var right := shoulder_point(z,1.0,1.0/3.0)
	var bank_height := maxf(FrozenWavesProfile.point(z,-1.0).y,FrozenWavesProfile.point(z,1.0).y)
	var height := maxf(34.0,bank_height-minf(left.y,right.y)+30.0)
	var phase := (local_z-ARCH_START)/float(ARCH_END-ARCH_START)
	height+=5.0*sin(phase*PI)+2.5*sin(phase*TAU*1.5)
	var row: Array[Vector3] = []
	for i in range(25):
		var angle := PI*float(i)/24.0
		var t := (1.0-cos(angle))*0.5
		var x := lerpf(left.x,right.x,t)
		var y := lerpf(left.y,right.y,t)-2.5+height*sin(angle)
		# Thick, irregular glacier shell. Feet are buried in the terrain;
		# the opening remains hollow and the interior is actual collision.
		if outer:
			var thickness := 4.0+1.4*sin(angle*3.0+phase*TAU)*sin(angle)
			x-=thickness*cos(angle)
			y+=thickness*sin(angle)
		row.append(Vector3(x,y,z))
	return row

static func _curl_row(local_z: float, outer: bool) -> Array[Vector3]:
	var z := float(FrozenWavesProfile.ANCHOR.y)+local_z
	var base := shoulder_point(z,1.0,2.0/3.0)
	var envelope := smoothstep(float(CURL_START),CURL_START+45.0,local_z)*(1.0-smoothstep(CURL_END-45.0,float(CURL_END),local_z))
	var radius := lerpf(0.8,9.5,envelope)
	var row: Array[Vector3] = []
	for i in range(25):
		# More than a semicircle: a real curled/overhanging lip, not a
		# vertical wall. Inner face rolls directly out of the outer bank.
		var a := 3.55*float(i)/24.0
		var x := base.x+radius*sin(a)
		var y := base.y+radius*(1.0-cos(a))
		if outer:
			var thick := lerpf(0.2,2.2,envelope)
			x+=thick*sin(a)
			y-=thick*cos(a)
		row.append(Vector3(x,y,z))
	return row

static func _color(index: int, count: int, z: float, outer: bool) -> Color:
	var t := float(index)/float(count-1)
	var strata := 0.5+0.5*sin(t*31.0+sin(z*0.075)*1.3+z*0.035)
	var tone := ICE.lerp(LIGHT_ICE,0.25+strata*0.38)
	return tone.lerp(SNOW,0.52+0.34*sin(t*PI)) if outer else tone

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ca: Color,cb: Color,cc: Color) -> void:
	st.set_color(ca); st.add_vertex(a)
	st.set_color(cb); st.add_vertex(b)
	st.set_color(cc); st.add_vertex(c)

static func _strip(st: SurfaceTool,a: Array[Vector3],b: Array[Vector3],flip: bool,outer: bool) -> void:
	for i in range(a.size()-1):
		var ca := _color(i,a.size(),a[i].z,outer)
		var cb := _color(i+1,a.size(),a[i+1].z,outer)
		var cc := _color(i+1,b.size(),b[i+1].z,outer)
		var cd := _color(i,b.size(),b[i].z,outer)
		if flip:
			_tri(st,a[i],b[i+1],a[i+1],ca,cc,cb)
			_tri(st,a[i],b[i],b[i+1],ca,cd,cc)
		else:
			_tri(st,a[i],a[i+1],b[i+1],ca,cb,cc)
			_tri(st,a[i],b[i+1],b[i],ca,cc,cd)

static func _wall(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,flip: bool) -> void:
	if flip:
		_tri(st,a,c,b,ICE,LIGHT_ICE,SNOW)
		_tri(st,a,d,c,ICE,SNOW,LIGHT_ICE)
	else:
		_tri(st,a,b,c,ICE,SNOW,LIGHT_ICE)
		_tri(st,a,c,d,ICE,LIGHT_ICE,SNOW)

static func shell_mesh(arch: bool) -> ArrayMesh:
	var start := ARCH_START if arch else CURL_START
	var end := ARCH_END if arch else CURL_END
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := _arch_row(start,false) if arch else _curl_row(start,false)
	var outer := _arch_row(start,true) if arch else _curl_row(start,true)
	# Caps and both side walls close the solid yet preserve the interior opening.
	for i in range(inner.size()-1):
		_wall(st,inner[i],inner[i+1],outer[i+1],outer[i],not arch)
	for local_z in range(start+4,end+1,4):
		var next_inner := _arch_row(local_z,false) if arch else _curl_row(local_z,false)
		var next_outer := _arch_row(local_z,true) if arch else _curl_row(local_z,true)
		_strip(st,inner,next_inner,arch,false)
		_strip(st,outer,next_outer,not arch,true)
		_wall(st,inner.front(),outer.front(),next_outer.front(),next_inner.front(),arch)
		_wall(st,inner.back(),next_inner.back(),next_outer.back(),outer.back(),arch)
		inner=next_inner
		outer=next_outer
	for i in range(inner.size()-1):
		_wall(st,inner[i],outer[i],outer[i+1],inner[i+1],not arch)
	st.index()
	st.generate_normals()
	return st.commit()

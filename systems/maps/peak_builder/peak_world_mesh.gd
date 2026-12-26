class_name PeakWorldMesh extends Node3D
## One continuous terrain surface, with coarse massifs and detailed carved courses. Mesh is the collision.
const SNOW := Color(0.94,0.97,0.96)
const ICE := [Color(0.11,0.64,0.61),Color(0.20,0.55,0.85),Color(0.91,0.38,0.22)]
const PINE := preload("res://assets/environments/meshes/decoration/pine_tree.tscn")
var definition: PeakWorldDefinition
var surface: StaticBody3D
var chunk_count := 0
var triangle_count := 0
var build_ms := 0
var _base_cache: Dictionary = {}

# 40 m distant terrain; full 2 x 1 m resolution in the old range and
# around each registered route. Coarse/fine edges share exact vertices.
const GRID := 40
const TILE := 800
static var macro_cache_key := ""
static var macro_cache: Array = []
var detail_regions: Array[Rect2i] = []

func build(data: PeakWorldDefinition, collision: bool = true, selected_lane: int = -1, selected_module: int = -1, preview: bool = false) -> void:
	definition = data
	var started := Time.get_ticks_msec()
	var material := _terrain_material()
	var order: Array[int] = []
	for i in range(data.routes.size()):
		order.append(i)
	order.sort_custom(func(a,b): return data.routes[a].anchor.x<data.routes[b].anchor.x)
	detail_regions = _regions(data)
	# Cache the immutable coarse mesh for repeated preview/playtest edits.
	# Adding a remote route changes only the coarse partition key; base heights
	# remain deterministic. Never instantiate duplicate overlapping colliders.
	var key := str(detail_regions)
	for route in data.routes:
		key += str(route.footprint())
	if key!=macro_cache_key:
		macro_cache.clear()
		_build_macro()
		macro_cache_key=key
	for entry in macro_cache:
		_attach(entry[0],entry[1],material,collision)
	for region in detail_regions:
		_build_detail(region,order,material,collision,selected_lane,selected_module)
	_base_cache.clear()
	for route in data.routes:
		if route.is_frozen_waves():
			_build_frozen_formations(material,collision,preview)
			break
	build_ms = Time.get_ticks_msec()-started
	_decorate()
	if not preview:
		_build_distant_range()
	var scenery := PeakRangeArt.new()
	add_child(scenery)
	scenery.build(data)
	if preview:
		for feature in PeakWorldDefinition.LANDMARKS:
			_landmark(feature[0],feature[1],feature[2],0.065)
		_landmark("PENGUIN PEAK SUMMIT",PeakRangeTerrain.SUMMIT_X,PeakRangeTerrain.SUMMIT_Z,1.8)
		_landmark("FROZEN RIVER",PeakRangeTerrain.SUMMIT_X,PeakRangeTerrain.river_z(PeakRangeTerrain.SUMMIT_X),1.5)
		_landmark("EAST MASSIF",2700.0,-3120.0,1.5)
		_landmark("WEST RIDGE",-4300.0,-1400.0,1.4)
	else:
		_landmark("SUMMIT  ·  RIVER ↓",PeakRangeTerrain.SUMMIT_X-20,PeakRangeTerrain.SUMMIT_Z+35,0.12)
		_landmark("FROZEN RIVER",PeakRangeTerrain.SUMMIT_X-35,PeakRangeTerrain.river_z(PeakRangeTerrain.SUMMIT_X),0.20)
	for lane in range(data.routes.size()):
		var route := data.routes[lane]
		if route.is_frozen_waves() and preview:
			_landmark("FROZEN WAVES",route.anchor.x,route.anchor.y,1.3)
		_gate(lane,route.anchor.y+3.0,"START")
		_gate(lane,route.anchor.y+route.length_m()-4.0,"FINISH")
		if route.is_frozen_waves() and not preview:
			for i in range(FrozenWavesProfile.GAPS.size()):
				_gate(lane,FrozenWavesProfile.gap_launch_z(i)-28.0,"TRANSFER %d/%d" % [i+1,FrozenWavesProfile.GAPS.size()])
			for i in range(FrozenWavesProfile.BANK_GATES.size()):
				_wave_bank_gate(lane,i)

func _landmark(title: String,x: float,z: float,scale_m: float) -> void:
	var label := Label3D.new()
	label.text = title
	label.font_size = 100
	label.pixel_size = scale_m
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(x,definition.terrain_height(x,z)+maxf(8.0,scale_m*95.0),z)
	add_child(label)

func _regions(data: PeakWorldDefinition) -> Array[Rect2i]:
	var result: Array[Rect2i] = [PeakWorldDefinition.LEGACY_REGION]
	for route in data.routes:
		var area := route.footprint()
		var i := 0
		while i<result.size():
			if area.grow(1).intersects(result[i]):
				area=area.merge(result[i])
				result.remove_at(i)
				i=0
			else:
				i+=1
		result.append(area)
	result.sort_custom(func(a,b): return a.position.x<b.position.x or (a.position.x==b.position.x and a.position.y<b.position.y))
	return result

func _axis(minimum: int,maximum: int,horizontal: bool) -> Array:
	var axis := {}
	for coordinate in range(minimum,maximum+1,GRID):
		axis[coordinate]=true
	for region in detail_regions:
		axis[region.position.x if horizontal else region.position.y]=true
		axis[region.end.x if horizontal else region.end.y]=true
	var values := axis.keys()
	values.sort()
	return values

func _build_macro() -> void:
	var xs := _axis(int(PeakWorldDefinition.X_MIN),int(PeakWorldDefinition.X_MAX),true)
	var zs := _axis(int(PeakWorldDefinition.Z_MIN),int(PeakWorldDefinition.Z_MAX),false)
	# Batch the coarse cells into regular tiles. The axis includes every fine
	# region boundary and tile boundary, so neighbours agree on every edge.
	var tiles: Dictionary = {}
	for zi in range(zs.size()-1):
		var z0 := int(zs[zi]); var z1 := int(zs[zi+1])
		var nearby: Array[Rect2i] = []
		for region in detail_regions:
			if z0<=region.end.y and z1>=region.position.y:
				nearby.append(region)
		for xi in range(xs.size()-1):
			var x0 := int(xs[xi]); var x1 := int(xs[xi+1])
			var inside := false
			var edges := 0
			for r in nearby:
				if r.has_point(Vector2i(x0,z0)):
					inside=true
					break
				if x0>=r.position.x and x1<=r.end.x:
					if z0==r.end.y: edges |= 1
					if z1==r.position.y: edges |= 4
				if z0>=r.position.y and z1<=r.end.y:
					if x1==r.position.x: edges |= 2
					if x0==r.end.x: edges |= 8
			if inside:
				continue
			var tile := Vector2i(floori((x0-PeakWorldDefinition.X_MIN)/TILE),floori((z0-PeakWorldDefinition.Z_MIN)/TILE))
			if not tiles.has(tile):
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tiles[tile]=tool
			_macro_cell(tiles[tile],x0,x1,z0,z1,edges)
		_base_cache.erase(z0)
	for tool in tiles.values():
		tool.index()
		tool.generate_normals()
		var mesh: ArrayMesh = tool.commit()
		macro_cache.append([mesh,mesh.create_trimesh_shape()])
	_base_cache.clear()

func _macro_cell(st: SurfaceTool,x0: int,x1: int,z0: int,z1: int,edges: int) -> void:
	var a := _base_vertex(x0,z0)
	var b := _base_vertex(x1,z0)
	var c := _base_vertex(x1,z1)
	var d := _base_vertex(x0,z1)
	if edges==0:
		_vertex(st,a); _vertex(st,b); _vertex(st,c)
		_vertex(st,a); _vertex(st,c); _vertex(st,d)
		return
	# Fan triangulation only next to a fine region. Its perimeter exactly
	# matches the detailed 2m horizontal / 1m vertical boundary samples.
	var ring: Array = [a]
	if edges&1:
		for x in range(x0+2,x1,2): ring.append(_base_vertex(x,z0))
	ring.append(b)
	if edges&2:
		for z in range(z0+1,z1): ring.append(_base_vertex(x1,z))
	ring.append(c)
	if edges&4:
		for x in range(x1-2,x0,-2): ring.append(_base_vertex(x,z1))
	ring.append(d)
	if edges&8:
		for z in range(z1-1,z0,-1): ring.append(_base_vertex(x0,z))
	var x := (x0+x1)*0.5
	var z := (z0+z1)*0.5
	var middle := [Vector3(x,definition.terrain_height(x,z),z),_snow(x,z)]
	for i in range(ring.size()):
		_vertex(st,ring[i]); _vertex(st,ring[(i+1)%ring.size()]); _vertex(st,middle)

func _build_detail(region: Rect2i,order: Array[int],material: Material,collision: bool,selected_lane: int,selected_module: int) -> void:
	var local_order: Array[int] = []
	for lane in order:
		if region.encloses(definition.routes[lane].footprint()):
			local_order.append(lane)
	# Use larger collision chunks for the long authored signature while
	# retaining the precise metre-by-metre lip and catch geometry.
	var chunk_length := 64
	if local_order.size()==1 and definition.routes[local_order[0]].is_frozen_waves():
		chunk_length=256
	for chunk_z in range(region.position.y,region.end.y,chunk_length):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for z in range(chunk_z,mini(chunk_z+chunk_length,region.end.y)):
			var left := region.position.x
			for lane in local_order:
				var area := definition.routes[lane].footprint()
				if z<area.position.y or z>=area.end.y:
					continue
				_base_strip(st,left,area.position.x,z)
				_strip(st,_route_row(lane,z,selected_lane,selected_module),_route_row(lane,z+1,selected_lane,selected_module))
				left=area.end.x
			_base_strip(st,left,region.end.x,z)
			_base_cache.erase(z)
		st.index()
		st.generate_normals()
		var mesh := st.commit()
		_attach(mesh,mesh.create_trimesh_shape() if collision else null,material,collision)
	_base_cache.clear()

func _attach(mesh: ArrayMesh,shape: Shape3D,material: Material,collision: bool,body_name: String = "") -> void:
	var visual := MeshInstance3D.new()
	visual.mesh=mesh
	visual.material_override=material
	var body := StaticBody3D.new()
	body.name=body_name if not body_name.is_empty() else "Terrain_%d" % chunk_count
	body.collision_layer=2
	body.collision_mask=1
	add_child(body)
	body.add_child(visual)
	if surface==null: surface=body
	if collision:
		var node := CollisionShape3D.new()
		node.name="CollisionShape3D"
		node.shape=shape
		body.add_child(node)
	chunk_count+=1
	triangle_count+=int(mesh.surface_get_array_index_len(0)/3.0)

func _vertex(st: SurfaceTool, v: Array) -> void:
	st.set_color(v[1])
	st.add_vertex(v[0])

func _snow(x: float,z: float,y: float = INF) -> Color:
	if absf(x)>256.0 or z< -128.0 or z>512.0:
		return PeakRangeTerrain.color(x,z,y if is_finite(y) else definition.terrain_height(x,z))
	var rock := smoothstep(0.5,0.95,sin(x*0.25+z*0.13)*cos(z*0.19+x*0.17))
	return SNOW.lerp(Color(0.40,0.51,0.59),rock*0.55)

func _base_vertex(x: float,z: float) -> Array:
	var row: Dictionary = _base_cache.get_or_add(int(z),{})
	if not row.has(int(x)):
		var y := definition.terrain_height(x,z)
		row[int(x)] = [Vector3(x,y,z),_snow(x,z,y)]
	return row[int(x)]

func _base_row(left: int,right: int,z: int) -> Array:
	var row: Array = []
	for x in range(left,right+1,2):
		row.append(_base_vertex(x,z))
	return row

func _base_strip(st: SurfaceTool,left: int,right: int,z: int) -> void:
	if left>=right:
		return
	_strip(st,_base_row(left,right,z),_base_row(left,right,z+1))

# The boundary rows of each footprint use exactly the same base grid, so
# both the neighbouring patches and the unchanged mountain share vertices.
func _route_row(lane: int,z: int,selected_lane: int,selected_module: int) -> Array:
	var route := definition.routes[lane]
	var area := route.footprint()
	if z==area.position.y or z==area.end.y:
		return _base_row(area.position.x,area.end.x,z)
	var local_z := z-route.anchor.y
	var active := local_z>=0 and local_z<=route.length_m()
	var highlight := false
	if lane==selected_lane and selected_module>=0 and selected_module<route.modules.size():
		var start := 12.0
		for i in range(selected_module):
			start += route.modules[i].length_m
		highlight = local_z>=start and local_z<=start+route.modules[selected_module].length_m
	var result: Array = []
	var left := _base_vertex(area.position.x,z)[0] as Vector3
	var right := _base_vertex(area.end.x,z)[0] as Vector3
	var a := definition.route_point(lane,z,-1.0)
	var b := definition.route_point(lane,z,1.0)
	_shoulder(result,left,a,z,true)
	for i in range(11):
		var u := -1.0+float(i)*0.2
		var point := definition.route_point(lane,z,u)
		var color: Color = ICE[lane%ICE.size()].lerp(SNOW,absf(u)*0.7) if active else SNOW
		if route.is_frozen_waves() and active:
			color=Color(0.11,0.60,0.72).lerp(Color(0.82,0.94,0.96),pow(absf(u),1.6)*0.72)
		if highlight:
			color = color.lerp(Color(1.0,0.86,0.3),0.75)
		result.append([point,color])
	_shoulder(result,b,right,z,false,route.is_frozen_waves())
	return result

func _shoulder(result: Array,a: Vector3,b: Vector3,z: float,from_base: bool,crest: bool = false) -> void:
	# The core samples are emitted separately; the outer edge is always exact base.
	for i in range(0,6) if from_base else range(1,7):
		var t := float(i)/6.0
		var point := a.lerp(b,t)
		var edge := b if from_base else a
		var strength := smoothstep(0.0,1.0,t if from_base else 1.0-t)
		var offset := edge.y-definition.terrain_height(edge.x,z)
		point.y = definition.terrain_height(point.x,z)+offset*strength
		var color := _snow(point.x,z)
		if crest:
			point.y=FrozenWavesFormations.shelf_height(z,t,point.y)
			color=color.lerp(Color(0.22,0.70,0.78),FrozenWavesFormations.shelf_strength(z)*sin(t*PI)*0.84)
		result.append([point,color])

func _strip(st: SurfaceTool,a: Array,b: Array) -> void:
	# Normal course rows align at corresponding profile samples.
	if a.size()==b.size():
		for i in range(a.size()-1):
			_vertex(st,a[i]); _vertex(st,a[i+1]); _vertex(st,b[i+1])
			_vertex(st,a[i]); _vertex(st,b[i+1]); _vertex(st,b[i])
		return
	# Stitch the regular base-grid end row to the variable profile row.
	var i := 0
	var j := 0
	while i<a.size()-1 or j<b.size()-1:
		if i<a.size()-1 and (j==b.size()-1 or a[i+1][0].x<=b[j+1][0].x):
			_vertex(st,a[i]); _vertex(st,a[i+1]); _vertex(st,b[j])
			i += 1
		else:
			_vertex(st,a[i]); _vertex(st,b[j+1]); _vertex(st,b[j])
			j += 1

func _decorate() -> void:
	for lane in range(2):
		for index in range(12):
			var z := float(14+index*17)
			var x: float = (PeakWorldDefinition.LANE_X[lane]+PeakWorldDefinition.LANE_X[lane+1])*0.5 + float((PeakWorldDefinition.TERRAIN_SEED+index*19)%9-4)
			var occupied := false
			for route in definition.routes:
				if route.footprint().has_point(Vector2i(roundi(x),roundi(z))):
					occupied = true
					break
			if occupied:
				continue
			var tree := PINE.instantiate() as Node3D
			add_child(tree)
			tree.position = Vector3(x,definition.terrain_height(x,z),z)
			tree.scale = Vector3.ONE*(0.8+float(index%4)*0.15)

func _gate(lane: int,z: float,label_text: String) -> void:
	var center := definition.route_point(lane,z,0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = ICE[lane%ICE.size()]
	for side in [-1.0,1.0]:
		var pole := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.25,4,0.25)
		pole.mesh = box
		pole.material_override = material
		add_child(pole)
		pole.position = definition.route_point(lane,z,side)+Vector3.UP*2.0
	var label := Label3D.new()
	label.text = ("%s  ·  %s" % [definition.routes[lane].display_name().to_upper(),label_text]) if definition.routes[lane].is_frozen_waves() else ("ROUTE %d  ·  %s" % [lane+1,label_text])
	label.font_size = 100
	label.pixel_size = 0.018
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = center+Vector3.UP*5.2
	add_child(label)

func _wave_bank_gate(lane: int,index: int) -> void:
	var z := FrozenWavesProfile.bank_gate_z(index)
	var center_u := float(FrozenWavesProfile.BANK_GATES[index][1])/FrozenWavesProfile.HALF_WIDTH
	var material := StandardMaterial3D.new()
	material.albedo_color=Color(0.96,0.35,0.12)
	for side in [-1.0,1.0]:
		var u: float=center_u+float(side)*FrozenWavesProfile.BANK_GATE_RADIUS/FrozenWavesProfile.HALF_WIDTH
		var pole := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size=Vector3(0.45,5.0,0.45)
		pole.mesh=box
		pole.material_override=material
		add_child(pole)
		pole.position=definition.route_point(lane,z,u)+Vector3.UP*2.5
	var label := Label3D.new()
	label.text="BANK %d/%d • CARVE THROUGH" % [index+1,FrozenWavesProfile.BANK_GATES.size()]
	label.font_size=96
	label.pixel_size=0.024
	label.modulate=Color(1.0,0.90,0.65)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=definition.route_point(lane,z,center_u)+Vector3.UP*6.0
	add_child(label)

func _build_frozen_formations(material: Material,collision: bool,preview: bool) -> void:
	for arch in [true,false]:
		var mesh := FrozenWavesFormations.shell_mesh(arch)
		var shape := mesh.create_trimesh_shape() if collision else null
		if shape!=null:
			shape.backface_collision=true
		_attach(mesh,shape,material,collision,"IceCathedral" if arch else "CrestCurl")
	var arch_z := float(FrozenWavesProfile.ANCHOR.y)+FrozenWavesFormations.ARCH_START-10.0
	_formation_label("ICE CATHEDRAL",FrozenWavesProfile.point(arch_z,0.0),preview)
	_formation_label("CREST FREERIDE",FrozenWavesFormations.shelf_spawn(),preview)

func _formation_label(title: String,p: Vector3,preview: bool) -> void:
	var label := Label3D.new()
	label.text=title
	label.font_size=96
	label.pixel_size=0.5 if preview else 0.045
	label.modulate=Color(0.99,0.91,0.66)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=p+Vector3.UP*(65.0 if preview else 8.0)
	add_child(label)

# World-space procedural surface relief. No vertex displacement: the
# authored racing surface and its collision remain exactly identical.
func _terrain_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 world_pos;
varying vec4 terrain_color;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	terrain_color = COLOR;
}
float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),
	mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),
	mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void fragment() {
	vec3 base = terrain_color.rgb;
	float ice = smoothstep(0.08,0.30,base.b-base.r);
	float broad = noise3(world_pos*0.055);
	float detail_fade = 1.0-smoothstep(35.0,180.0,length(VERTEX));
	float fine = noise3(world_pos*2.8);
	float strata = sin(world_pos.y*0.42+noise3(world_pos*0.12)*4.0);
	float relief = (fine-0.5)*mix(0.025,0.009,ice)*detail_fade;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy,NORMAL);
	vec3 r2 = cross(NORMAL,dx);
	float det = dot(dx,r1);
	vec3 gradient = sign(det)*(dFdx(relief)*r1+dFdy(relief)*r2);
	NORMAL = normalize(max(abs(det),0.000001)*NORMAL-gradient);
	ALBEDO = base * (0.92+0.14*broad+0.035*strata*ice+0.06*(fine-0.5)*detail_fade);
	ROUGHNESS = mix(0.88,0.29,ice);
	SPECULAR = mix(0.25,0.52,ice);
}
"""
	var material := ShaderMaterial.new()
	material.shader=shader
	return material

# Visual-only horizon ring. Inner perimeter samples the exact playable
# boundary; no overlapping ground, collision, routes or spawn locations.
func _build_distant_range() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 9
	const SEGMENTS := 1000
	var rows: Array = []
	for ring in range(RINGS):
		var radius := 5000.0+float(ring)*1800.0
		var row: Array = []
		for i in range(SEGMENTS):
			var side := i/250
			var t := float(i%250)/250.0
			var xz := Vector2.ZERO
			match int(side):
				0: xz=Vector2(lerpf(-radius,radius,t),-radius)
				1: xz=Vector2(radius,lerpf(-radius,radius,t))
				2: xz=Vector2(lerpf(radius,-radius,t),radius)
				3: xz=Vector2(-radius,lerpf(radius,-radius,t))
			var x := xz.x
			var z := xz.y
			var edge := xz*(5000.0/radius)
			var base := definition.terrain_height(edge.x,edge.y)
			var blend := smoothstep(0.0,2.0,float(ring))
			var ridges := pow(absf(sin(x*0.00052+z*0.00037+sin(z*0.00024))),2.2)
			var peaks := pow(absf(cos(x*0.00031-z*0.00043)),3.0)
			var h := 100.0+1900.0*ridges*peaks+420.0*absf(sin(x*0.0012+z*0.0009))
			var y := lerpf(base,h,blend)
			var color := PeakRangeTerrain.color(x,z,y).lerp(Color(0.57,0.72,0.83),float(ring)*0.065)
			row.append([Vector3(x,y,z),color])
		rows.append(row)
	for ring in range(RINGS-1):
		for i in range(SEGMENTS):
			var j := (i+1)%SEGMENTS
			_vertex(st,rows[ring][i]); _vertex(st,rows[ring+1][i]); _vertex(st,rows[ring+1][j])
			_vertex(st,rows[ring][i]); _vertex(st,rows[ring+1][j]); _vertex(st,rows[ring][j])
	st.index()
	st.generate_normals()
	var visual := MeshInstance3D.new()
	visual.name="DistantAlpineRange"
	visual.mesh=st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=0.95
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	visual.material_override=material
	add_child(visual)

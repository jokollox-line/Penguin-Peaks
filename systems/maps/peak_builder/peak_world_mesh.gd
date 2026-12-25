class_name PeakWorldMesh extends Node3D
## Single watertight terrain surface, including carved course profiles. Mesh is the collision.
const SNOW := Color(0.86,0.94,0.98)
const ICE := [Color(0.26,0.71,0.58),Color(0.29,0.63,0.90),Color(0.85,0.41,0.28)]
const PINE := preload("res://assets/environments/meshes/decoration/pine_tree.tscn")
var definition: PeakWorldDefinition
var surface: StaticBody3D
var chunk_count := 0
var triangle_count := 0
var build_ms := 0
var _base_cache: Dictionary = {}

func build(data: PeakWorldDefinition, collision: bool = true, selected_lane: int = -1, selected_module: int = -1, preview: bool = false) -> void:
	definition = data
	# 64 m collision strips share the same exact grid rows at their seams.
	# No terrain is regenerated from the player's current course seed.
	var order: Array[int] = []
	for i in range(data.routes.size()):
		order.append(i)
	order.sort_custom(func(a,b): return data.routes[a].anchor.x<data.routes[b].anchor.x)
	var started := Time.get_ticks_msec()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.76
	for chunk_z in range(int(PeakWorldDefinition.Z_MIN),int(PeakWorldDefinition.Z_MAX),64):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for z in range(chunk_z,mini(chunk_z+64,int(PeakWorldDefinition.Z_MAX))):
			var left := int(PeakWorldDefinition.X_MIN)
			for lane in order:
				var area := data.routes[lane].footprint()
				if z<area.position.y or z>=area.end.y:
					continue
				_base_strip(st,left,area.position.x,z)
				_strip(st,_route_row(lane,z,selected_lane,selected_module),_route_row(lane,z+1,selected_lane,selected_module))
				left = area.end.x
			_base_strip(st,left,int(PeakWorldDefinition.X_MAX),z)
			_base_cache.erase(z)
		st.index()
		st.generate_normals()
		var mesh := st.commit()
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.material_override = material
		var body := StaticBody3D.new()
		body.name = "Terrain_%d" % chunk_z
		body.collision_layer = 2
		body.collision_mask = 1
		add_child(body)
		body.add_child(visual)
		if surface == null:
			surface = body
		if collision:
			var shape := CollisionShape3D.new()
			shape.shape = mesh.create_trimesh_shape()
			body.add_child(shape)
		chunk_count += 1
		triangle_count += int(mesh.surface_get_array_index_len(0)/3.0)
	_base_cache.clear()
	build_ms = Time.get_ticks_msec()-started
	_decorate()
	if preview:
		for feature in PeakWorldDefinition.LANDMARKS:
			var label := Label3D.new()
			label.text = feature[0]
			label.font_size = 100
			label.pixel_size = 0.065
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.position = Vector3(feature[1],data.terrain_height(feature[1],feature[2])+8.0,feature[2])
			add_child(label)
	for lane in range(data.routes.size()):
		var route := data.routes[lane]
		_gate(lane,route.anchor.y+3.0,"START")
		_gate(lane,route.anchor.y+route.length_m()-4.0,"FINISH")

func _vertex(st: SurfaceTool, v: Array) -> void:
	st.set_color(v[1])
	st.add_vertex(v[0])

func _snow(x: float,z: float) -> Color:
	var rock := smoothstep(0.5,0.95,sin(x*0.25+z*0.13)*cos(z*0.19+x*0.17))
	return SNOW.lerp(Color(0.40,0.48,0.56),rock*0.55)

func _base_vertex(x: float,z: float) -> Array:
	var row: Dictionary = _base_cache.get_or_add(int(z),{})
	if not row.has(int(x)):
		row[int(x)] = [Vector3(x,definition.terrain_height(x,z),z),_snow(x,z)]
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
		if highlight:
			color = color.lerp(Color(1.0,0.86,0.3),0.75)
		result.append([point,color])
	_shoulder(result,b,right,z,false)
	return result

func _shoulder(result: Array,a: Vector3,b: Vector3,z: float,from_base: bool) -> void:
	# The core samples are emitted separately; the outer edge is always exact base.
	for i in range(0,6) if from_base else range(1,7):
		var t := float(i)/6.0
		var point := a.lerp(b,t)
		var edge := b if from_base else a
		var strength := smoothstep(0.0,1.0,t if from_base else 1.0-t)
		var offset := edge.y-definition.terrain_height(edge.x,z)
		point.y = definition.terrain_height(point.x,z)+offset*strength
		result.append([point,_snow(point.x,z)])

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
	label.text = "ROUTE %d  ·  %s" % [lane+1,label_text]
	label.font_size = 100
	label.pixel_size = 0.018
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = center+Vector3.UP*5.2
	add_child(label)

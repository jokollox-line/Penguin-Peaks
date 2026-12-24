class_name PeakWorldMesh extends Node3D
## Single watertight terrain surface, including carved course profiles. Mesh is the collision.
const SNOW := Color(0.86,0.94,0.98)
const ICE := [Color(0.26,0.71,0.58),Color(0.29,0.63,0.90),Color(0.85,0.41,0.28)]
const PINE := preload("res://assets/environments/meshes/decoration/pine_tree.tscn")
var definition: PeakWorldDefinition
var surface: StaticBody3D

func build(data: PeakWorldDefinition, collision: bool = true, selected_lane: int = -1, selected_module: int = -1) -> void:
	definition = data
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := _row(int(PeakWorldDefinition.Z_MIN),selected_lane,selected_module)
	for z in range(int(PeakWorldDefinition.Z_MIN)+1,int(PeakWorldDefinition.Z_MAX)+1):
		var next := _row(z,selected_lane,selected_module)
		for i in range(prev.size()-1):
			_vertex(st,prev[i]); _vertex(st,prev[i+1]); _vertex(st,next[i+1])
			_vertex(st,prev[i]); _vertex(st,next[i+1]); _vertex(st,next[i])
		prev = next
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.76
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	surface = StaticBody3D.new()
	surface.collision_layer = 2
	surface.collision_mask = 1
	add_child(surface)
	surface.add_child(visual)
	if collision:
		var shape := CollisionShape3D.new()
		shape.shape = mesh.create_trimesh_shape()
		surface.add_child(shape)
	_decorate()
	for lane in range(3):
		_gate(lane,3.0,"START")
		_gate(lane,definition.routes[lane].length_m()-4.0,"FINISH")

func _vertex(st: SurfaceTool, v: Array) -> void:
	st.set_color(v[1])
	st.add_vertex(v[0])

func _snow(x: float,z: float) -> Color:
	var rock := smoothstep(0.5,0.95,sin(x*0.25+z*0.13)*cos(z*0.19+x*0.17))
	return SNOW.lerp(Color(0.40,0.48,0.56),rock*0.55)

func _row(z: float,selected_lane: int,selected_module: int) -> Array:
	var result: Array = []
	var left := Vector3(PeakWorldDefinition.X_MIN,definition.terrain_height(PeakWorldDefinition.X_MIN,z),z)
	for lane in range(3):
		var right := definition.route_point(lane,z,-1.0)
		_gap(result,left,right,z)
		var route := definition.routes[lane]
		var active := z >= 0.0 and z <= route.length_m()
		var highlight := false
		if lane == selected_lane and selected_module >= 0 and selected_module < route.modules.size():
			var start := 12.0
			for i in range(selected_module):
				start += route.modules[i].length_m
			highlight = z >= start and z <= start+route.modules[selected_module].length_m
		for i in range(11):
			var u := -1.0+float(i)*0.2
			var p := definition.route_point(lane,z,u)
			var color: Color = ICE[lane].lerp(SNOW,absf(u)*0.7) if active else SNOW
			if highlight:
				color = color.lerp(Color(1.0,0.86,0.3),0.75)
			result.append([p,color])
		left = definition.route_point(lane,z,1.0)
	var outer := Vector3(PeakWorldDefinition.X_MAX,definition.terrain_height(PeakWorldDefinition.X_MAX,z),z)
	_gap(result,left,outer,z)
	result.append([outer,_snow(outer.x,z)])
	return result

func _gap(result: Array,a: Vector3,b: Vector3,z: float) -> void:
	# Common snow terrain is recovered away from the adjacent ice edges.
	for i in range(1,17):
		var t := float(i-1)/16.0
		if not result.is_empty() and i == 1:
			continue
		var point := a.lerp(b,t)
		var influence := smoothstep(0.0,0.38,t)*(1.0-smoothstep(0.62,1.0,t))
		point.y = lerpf(point.y,definition.terrain_height(point.x,z),influence)
		result.append([point,_snow(point.x,z)])

func _decorate() -> void:
	for lane in range(2):
		for index in range(12):
			var z := float(14+index*17)
			var x: float = (PeakWorldDefinition.LANE_X[lane]+PeakWorldDefinition.LANE_X[lane+1])*0.5 + float((PeakWorldDefinition.TERRAIN_SEED+index*19)%9-4)
			var tree := PINE.instantiate() as Node3D
			add_child(tree)
			tree.position = Vector3(x,definition.terrain_height(x,z),z)
			tree.scale = Vector3.ONE*(0.8+float(index%4)*0.15)

func _gate(lane: int,z: float,label_text: String) -> void:
	var center := definition.route_point(lane,z,0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = ICE[lane]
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

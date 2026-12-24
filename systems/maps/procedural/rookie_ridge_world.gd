class_name RookieRidgeWorld extends Node3D
## A continuous carved ice trail and two connected mountain flanks.
## Only the rideable trail is collidable; leaving the marked trail invalidates the run.
const TREE := preload("res://assets/environments/meshes/decoration/pine_tree.tscn")
const CABIN := preload("res://assets/environments/meshes/decoration/wooden_cabin.tscn")
const START_GATE := preload("res://assets/environments/meshes/decoration/starting_gate.tscn")
const FINISH_GATE := preload("res://assets/environments/meshes/decoration/finish_gate.tscn")

var route: DeterministicCourseGenerator.Route
var finish_z: float
var surface: StaticBody3D

func build(new_route: DeterministicCourseGenerator.Route) -> void:
	route = new_route
	finish_z = route.end.z + 12.0
	_build_trail()
	_build_flank(-1.0)
	_build_flank(1.0)
	_build_end_snow()
	_decorate()
	_gate(START_GATE, 8.0, CourseTrigger.TriggerType.START, "StartTrigger")
	_gate(FINISH_GATE, finish_z, CourseTrigger.TriggerType.FINISH, "FinishTrigger")

func _material(roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = roughness
	return material

func _vertex(st: SurfaceTool, point: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(point)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	_vertex(st, a, ca)
	_vertex(st, b, cb)
	_vertex(st, c, cc)
	_vertex(st, a, ca)
	_vertex(st, c, cc)
	_vertex(st, d, cd)

func _mesh(st: SurfaceTool, node_name: String, roughness: float) -> MeshInstance3D:
	st.index()
	st.generate_normals()
	var visual := MeshInstance3D.new()
	visual.name = node_name
	visual.mesh = st.commit()
	visual.material_override = _material(roughness)
	return visual

func _ice_color(u: float, z: float) -> Color:
	var base := Color(0.35, 0.72, 0.88).lerp(Color(0.68, 0.89, 0.96), absf(u))
	if absf(u) >= 0.99:
		return Color(0.86, 0.95, 1.0)
	return base.lightened(0.035 * sin(z * 0.31))

func _build_trail() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := int(route.end.z + DeterministicCourseGenerator.FINISH_LENGTH)
	for z in range(last):
		for lane in range(10):
			var u := -1.0 + lane * 0.2
			var v := u + 0.2
			_quad(st, route.sample(z, u), route.sample(z, v), route.sample(z+1, v), route.sample(z+1, u),
				_ice_color(u,z), _ice_color(v,z), _ice_color(v,z+1), _ice_color(u,z+1))
	surface = StaticBody3D.new()
	surface.name = "ContinuousIceTrail"
	surface.collision_layer = 2
	surface.collision_mask = 1
	add_child(surface)
	var visual := _mesh(st, "IceSurface", 0.32)
	surface.add_child(visual)
	var collision := CollisionShape3D.new()
	collision.shape = visual.mesh.create_trimesh_shape()
	surface.add_child(collision)

func _flank_point(z: float, distance: float, side: float) -> Vector3:
	var edge := route.sample(clampf(z, 0, route.end.z + DeterministicCourseGenerator.FINISH_LENGTH), side)
	var x := edge.x + side * distance
	# Carved banks meet the exact ice seam. Larger ridgelines beyond stay jagged and alpine.
	var join := smoothstep(0.0, 18.0, distance)
	var shoulder := 9.0 * sin(distance * 0.085)
	var near_ridge := 38.0 * exp(-pow((distance-46.0)/23.0, 2)) * (0.65 + 0.35*sin(z*0.041+side))
	var far_ridge := 88.0 * exp(-pow((distance-112.0)/37.0, 2)) * (0.72 + 0.28*cos(z*0.026-side*2.0))
	var crags := 7.0*sin(z*0.19+distance*0.23)*cos(distance*0.29-z*0.12)
	var detail := (shoulder + near_ridge + far_ridge + crags - distance*0.12) * join
	return Vector3(x, edge.y + detail, z)

func _snow_color(distance: float, z: float, side: float) -> Color:
	var rock := smoothstep(0.2, 0.82, sin(distance*0.32+z*0.16)*cos(z*0.28-side))
	rock *= smoothstep(12.0, 33.0, distance)
	return Color(0.86,0.93,0.98).lerp(Color(0.32,0.40,0.49), rock*0.78)

func _build_flank(side: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := int(route.end.z + 18.0) + 70
	for z in range(-48, last):
		var next_z := z+1
		for col in range(40):
			var d0 := col * 4.0
			var d1 := d0 + 4.0
			if side < 0:
				var tmp := d0
				d0 = d1
				d1 = tmp
			_quad(st, _flank_point(z,d0,side), _flank_point(z,d1,side),
				_flank_point(next_z,d1,side), _flank_point(next_z,d0,side),
				_snow_color(d0,z,side), _snow_color(d1,z,side),
				_snow_color(d1,next_z,side), _snow_color(d0,next_z,side))
	add_child(_mesh(st, "SnowRangeLeft" if side < 0 else "SnowRangeRight", 0.94))

func _build_end_snow() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var end_z := int(route.end.z + DeterministicCourseGenerator.FINISH_LENGTH)
	var snow := Color(0.86,0.93,0.98)
	for bounds in [Vector2i(-48,0), Vector2i(end_z,end_z+70)]:
		for z in range(bounds.x,bounds.y):
			for lane in range(10):
				var u := -1.0+lane*0.2
				var v := u+0.2
				_quad(st, route.sample(z,u), route.sample(z,v), route.sample(z+1,v), route.sample(z+1,u), snow,snow,snow,snow)
	add_child(_mesh(st,"SnowSummitAndRunout",0.9))

func _decorate() -> void:
	for side in [-1.0,1.0]:
		for i in range(30):
			var z := 5.0 + i * (route.end.z - 5.0) / 30.0
			var distance := 10.0 + fmod(i * 13.0, 25.0)
			var tree := TREE.instantiate() as Node3D
			add_child(tree)
			tree.position = _flank_point(z, distance, side)
			tree.scale = Vector3.ONE * (0.8 + fmod(i*0.37, 0.8))
			tree.rotation.y = i*1.7
		var cabin := CABIN.instantiate() as StaticBody3D
		cabin.collision_layer = 0
		cabin.collision_mask = 0
		add_child(cabin)
		cabin.position = _flank_point(4.0, 12.0, side)
	# Bright route-marker poles, spaced along visible banks, no collision.
	var pole := CylinderMesh.new()
	pole.top_radius = 0.10
	pole.bottom_radius = 0.10
	pole.height = 1.8
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(1.0,0.31,0.08)
	for z in range(14, int(finish_z), 10):
		for side in [-1.0,1.0]:
			var marker := MeshInstance3D.new()
			marker.mesh = pole
			marker.material_override = marker_mat
			add_child(marker)
			marker.position = route.sample(z,side) + Vector3.UP*0.8

func _gate(scene: PackedScene, z: float, kind: CourseTrigger.TriggerType, node_name: String) -> void:
	var gate := scene.instantiate() as Node3D
	add_child(gate)
	gate.position = route.sample(z,0.0)
	gate.scale = Vector3(3.2,1.65,1.0)
	var label := Label3D.new()
	label.text = "START" if kind == CourseTrigger.TriggerType.START else "FINISH"
	label.font_size = 100
	label.pixel_size = 0.012
	label.position = Vector3(0,4.4,-0.13)
	label.rotation.y = PI
	gate.add_child(label)
	var trigger := CourseTrigger.new()
	trigger.name = node_name
	trigger.trigger_type = kind
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12.0, 14.0, 2.0)
	shape.shape = box
	trigger.add_child(shape)
	add_child(trigger)
	trigger.position = route.sample(z, 0.0) + Vector3.UP*5.0

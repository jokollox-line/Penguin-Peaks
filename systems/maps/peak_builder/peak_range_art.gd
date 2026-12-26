class_name PeakRangeArt extends Node3D
## Original alpine surf-culture landmarks. Visual only: no course geometry,
## spawn points, terrain samples, race state or collision are altered.
const CABIN := preload("res://assets/environments/mountain_pass/rescue_hut.tscn")
const WOOD := Color(0.48,0.28,0.16)
const CREAM := Color(0.99,0.95,0.82)
const TEAL := Color(0.07,0.55,0.56)
const CORAL := Color(0.93,0.31,0.18)
const DARK := Color(0.09,0.18,0.22)
const PINE := Color(0.12,0.35,0.32)

func build(data: PeakWorldDefinition, checkpoint: Callable = Callable()) -> void:
	name="SurfAdventureScenery"
	# These coordinates are macro-grid vertices, so visual bases match the
	# coarse collision surface exactly; camps stay off the introductory line.
	_camp(data,"SummitSurfClub","PENGUIN SURF CLUB",Vector2(-1920,-3280),2.6,true)
	if checkpoint.is_valid(): await checkpoint.call()
	_camp(data,"GlacierLookout","GLACIER LOOKOUT",Vector2(-2160,-1440),2.0,false)
	if checkpoint.is_valid(): await checkpoint.call()
	_camp(data,"RiverBaseCamp","RIVER BASE CAMP",Vector2(-1880,2720),2.8,true)
	if checkpoint.is_valid(): await checkpoint.call()
	_forest(data)
	if checkpoint.is_valid(): await checkpoint.call()
	_populate_camps()
	if checkpoint.is_valid(): await checkpoint.call()
	_natural_assets(data)
	if checkpoint.is_valid(): await checkpoint.call()
	_camp_props()
	if checkpoint.is_valid(): await checkpoint.call()
	_exploration_shelters(data)

func _clear_site(data: PeakWorldDefinition,xz: Vector2,buffer: int) -> bool:
	var point := Vector2i(roundi(xz.x),roundi(xz.y))
	for route in data.routes:
		if route.footprint().grow(buffer).has_point(point):
			return false
	return true

func _material(color: Color,roughness: float=0.82) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=roughness
	return material

func _mesh(parent: Node3D,shape: Mesh,material: Material,at: Vector3,scale_by: Vector3=Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh=shape
	node.material_override=material
	node.position=at
	node.scale=scale_by
	parent.add_child(node)
	return node

func _box(parent: Node3D,at: Vector3,size: Vector3,material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size=size
	return _mesh(parent,mesh,material,at)

func _camp(data: PeakWorldDefinition,id: String,caption: String,xz: Vector2,multiplier: float,full: bool) -> void:
	if not _clear_site(data,xz,34):
		return
	var camp := Node3D.new()
	camp.name=id
	add_child(camp)
	camp.position=Vector3(xz.x,data.terrain_height(xz.x,xz.y),xz.y)
	camp.scale=Vector3.ONE*multiplier
	var timber := _material(WOOD)
	var teal := _material(TEAL)
	var coral := _material(CORAL)
	var cream := _material(CREAM)
	var dark := _material(DARK)
	# Oversized timber deck on long stilt legs to sit into the mountain slope.
	var deck_y := 1.1
	_box(camp,Vector3(0,deck_y,0),Vector3(6.6,0.28,4.7),timber)
	for x in [-2.7,2.7]:
		for z in [-1.6,1.6]:
			_box(camp,Vector3(x,-1.0,z),Vector3(0.24,4.1,0.24),timber)
	if full:
		var cabin := CABIN.instantiate() as Node3D
		camp.add_child(cabin)
		cabin.position=Vector3(0,deck_y+0.14,0.15)
		# Leaning ice-sliding gear: original simple rounded silhouettes, not
		# gameplay items and not copies of film props.
		var board := SphereMesh.new()
		board.radial_segments=12
		board.rings=5
		for i in range(3):
			var item := _mesh(camp,board,[teal,coral,cream][i],Vector3(-2.5+i*0.43,deck_y+0.95,-1.9),Vector3(0.34,1.45,0.11))
			item.rotation_degrees.z=-8.0+i*8.0
	else:
		# An open-sided overlook, distinct from the enclosed club and base camp.
		for x in [-2.2,2.2]:
			for z in [-1.4,1.4]:
				_box(camp,Vector3(x,deck_y+1.5,z),Vector3(0.17,3.0,0.17),timber)
		_box(camp,Vector3(0,deck_y+3.0,0),Vector3(5.1,0.24,3.7),teal)
		_box(camp,Vector3(0,deck_y+3.13,0),Vector3(4.9,0.12,3.5),cream)
		_box(camp,Vector3(0,deck_y+0.45,0.8),Vector3(3.0,0.22,0.65),timber)
	# Real legible destination signs and surf pennants on the approach side.
	_box(camp,Vector3(0,deck_y+2.55,-2.16),Vector3(3.6,0.6,0.12),teal)
	var sign := Label3D.new()
	sign.text=caption
	sign.font_size=44
	sign.pixel_size=0.008
	sign.outline_size=3
	sign.modulate=CREAM
	sign.position=Vector3(0,deck_y+2.55,-2.23)
	sign.rotation_degrees.y=180.0
	camp.add_child(sign)
	for side in [-1.0,1.0]:
		var x: float = float(side)*3.1
		_box(camp,Vector3(x,deck_y+2.2,-1.5),Vector3(0.09,4.4,0.09),dark)
		_box(camp,Vector3(x+0.42,deck_y+3.97,-1.5),Vector3(0.84,0.45,0.055),coral if side<0 else teal)

func _batch(id: String,shape: Mesh,material: StandardMaterial3D,transforms: Array[Transform3D]) -> void:
	var model := MultiMesh.new()
	model.transform_format=MultiMesh.TRANSFORM_3D
	model.mesh=shape
	model.instance_count=transforms.size()
	for n in range(transforms.size()):
		model.set_instance_transform(n,transforms[n])
	var node := MultiMeshInstance3D.new()
	node.name=id
	node.multimesh=model
	node.material_override=material
	add_child(node)

func _forest(data: PeakWorldDefinition) -> void:
	# Shelter the river banks in sparse groves, rather than cluttering the
	# glacier or generating expensive full-world random decoration.
	var rng := RandomNumberGenerator.new()
	rng.seed=2412
	var trunks: Array[Transform3D] = []
	var foliage: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	for anchor in range(-4440,4601,160):
		for side in [-1.0,1.0]:
			for i in range(4):
				var x := float(anchor+40*i)
				if absf(x-PeakRangeTerrain.SUMMIT_X)<160.0:
					continue
				var z := roundf((PeakRangeTerrain.river_z(x)+side*rng.randf_range(340.0,530.0)+5000.0)/40.0)*40.0-5000.0
				if not _clear_site(data,Vector2(x,z),8):
					continue
				var y := data.terrain_height(x,z)
				if y>230 or absf(data.terrain_height(x+20.0,z)-y)>7.0 or absf(data.terrain_height(x,z+20.0)-y)>7.0:
					continue
				var s := rng.randf_range(0.75,1.85)
				var basis := Basis.IDENTITY.scaled(Vector3.ONE*s)
				trunks.append(Transform3D(basis,Vector3(x,y+0.8*s,z)))
				foliage.append(Transform3D(basis,Vector3(x,y+3.2*s,z)))
				caps.append(Transform3D(basis,Vector3(x,y+3.92*s,z)))
	var trunk := CylinderMesh.new()
	trunk.top_radius=0.19
	trunk.bottom_radius=0.27
	trunk.height=2.2
	trunk.radial_segments=8
	trunk.rings=1
	var crown := CylinderMesh.new()
	crown.top_radius=0.03
	crown.bottom_radius=1.6
	crown.height=4.4
	crown.radial_segments=10
	crown.rings=1
	var snow_cap := CylinderMesh.new()
	snow_cap.top_radius=0.035
	snow_cap.bottom_radius=1.22
	snow_cap.height=3.0
	snow_cap.radial_segments=10
	snow_cap.rings=1
	_batch("ForestTrunks",trunk,_material(WOOD),trunks)
	_batch("ForestFoliage",crown,_material(PINE),foliage)
	_batch("ForestSnowCaps",snow_cap,_material(CREAM),caps)

# Original decorative penguin silhouettes. Kept off race collision.
func _populate_camps() -> void:
	for id in ["SummitSurfClub","GlacierLookout","RiverBaseCamp"]:
		var camp := get_node_or_null(id) as Node3D
		if camp == null:
			continue
		for i in range(3):
			var penguin := Node3D.new()
			penguin.name="PenguinVisitor%d" % i
			camp.add_child(penguin)
			penguin.position=Vector3(-1.9+float(i)*1.8,1.25,1.55)
			penguin.rotation.y=float(i-1)*0.45
			var body := SphereMesh.new()
			body.radial_segments=16
			body.rings=8
			var black := _material(DARK)
			var white := _material(CREAM)
			var orange := _material(Color(1.0,0.55,0.13))
			var accent := _material([TEAL,CORAL,Color(0.85,0.67,0.18)][i])
			_mesh(penguin,body,black,Vector3(0,0.48,0),Vector3(0.62,0.91,0.52))
			_mesh(penguin,body,white,Vector3(0,0.45,-0.20),Vector3(0.43,0.65,0.23))
			_mesh(penguin,body,black,Vector3(0,1.02,0),Vector3(0.48,0.48,0.45))
			_mesh(penguin,body,orange,Vector3(0,0.97,-0.25),Vector3(0.20,0.11,0.27))
			for side in [-1.0,1.0]:
				var x := float(side)
				_mesh(penguin,body,orange,Vector3(x*0.15,0.07,-0.08),Vector3(0.22,0.13,0.32))
				_mesh(penguin,body,white,Vector3(x*0.11,1.08,-0.19),Vector3(0.14,0.16,0.10))
				_mesh(penguin,body,black,Vector3(x*0.11,1.08,-0.24),Vector3(0.065,0.08,0.04))
				var flipper := _mesh(penguin,body,black,Vector3(x*0.34,0.48,0),Vector3(0.16,0.51,0.20))
				flipper.rotation.z=x*0.35
			_mesh(penguin,body,accent,Vector3(0,0.80,0),Vector3(0.49,0.14,0.47))
			var tween := penguin.create_tween().set_loops()
			tween.tween_property(penguin,"rotation:z",0.045,0.8+float(i)*0.2).set_trans(Tween.TRANS_SINE)
			tween.tween_property(penguin,"rotation:z",-0.045,0.8+float(i)*0.2).set_trans(Tween.TRANS_SINE)

# Deterministic decorative clusters, batched by mesh/material.
func _natural_assets(data: PeakWorldDefinition) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=82041
	var rocks: Array[Transform3D] = []
	var snow: Array[Transform3D] = []
	var crystals: Array[Transform3D] = []
	for gx in range(-4800,4801,240):
		for gz in range(-4800,4801,240):
			var x := float(gx)
			var z := float(gz)
			if not _clear_site(data,Vector2(x,z),80):
				continue
			if absf(x-PeakRangeTerrain.SUMMIT_X)<450.0 or PeakRangeTerrain.river_distance(x,z)<200.0:
				continue
			var y := data.terrain_height(x,z)
			if absf(data.terrain_height(x+20.0,z)-y)>9.0 or absf(data.terrain_height(x,z+20.0)-y)>9.0:
				continue
			if rng.randf()>0.48:
				continue
			var size := rng.randf_range(2.0,7.0)
			var scale_by := Vector3(size,size*rng.randf_range(0.55,0.9),size*rng.randf_range(0.65,1.3))
			var basis := Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(scale_by)
			rocks.append(Transform3D(basis,Vector3(x,y+size*0.12,z)))
			snow.append(Transform3D(basis.scaled(Vector3(0.88,0.42,0.88)),Vector3(x,y+size*0.42,z)))
			if y>400.0 and rng.randf()<0.32:
				for i in range(3):
					var h := rng.randf_range(1.5,4.0)
					var tilt := Basis(Vector3.FORWARD,rng.randf_range(-0.3,0.3)).scaled(Vector3(h*0.35,h,h*0.35))
					crystals.append(Transform3D(tilt,Vector3(x+size+float(i)*1.1,y+h*0.35,z)))
	var stone := SphereMesh.new()
	stone.radial_segments=7
	stone.rings=4
	var shard := CylinderMesh.new()
	shard.top_radius=0.02
	shard.bottom_radius=0.5
	shard.height=1.0
	shard.radial_segments=5
	shard.rings=1
	_batch("SlateBoulders",stone,_material(Color(0.30,0.39,0.46)),rocks)
	_batch("BoulderSnow",stone,_material(CREAM),snow)
	_batch("GlacialCrystals",shard,_material(Color(0.19,0.72,0.82),0.32),crystals)

# Small-scale surf culture props reuse the camp deck coordinate system.
func _camp_props() -> void:
	var timber := _material(WOOD)
	var cream := _material(CREAM)
	var teal := _material(TEAL)
	var coral := _material(CORAL)
	var dark := _material(DARK)
	for id in ["SummitSurfClub","GlacierLookout","RiverBaseCamp"]:
		var camp := get_node_or_null(id) as Node3D
		if camp == null:
			continue
		var props := Node3D.new()
		props.name="SurfCultureProps"
		camp.add_child(props)
		# Equipment rack, outside the central visitor standing area.
		for x in [-2.9,-2.1]:
			_box(props,Vector3(x,1.8,0.65),Vector3(0.10,1.25,0.10),timber)
		_box(props,Vector3(-2.5,2.1,0.65),Vector3(0.95,0.10,0.10),timber)
		var board := SphereMesh.new()
		board.radial_segments=12
		board.rings=6
		for i in range(3):
			var item := _mesh(props,board,[coral,teal,cream][i],Vector3(-2.85+float(i)*0.32,1.88,0.78),Vector3(0.24,1.18,0.12))
			item.rotation.z=0.14
		# Timber supply crates, each with a contrasting lid.
		for i in range(2):
			var at := Vector3(2.6,1.48+float(i)*0.46,-0.65)
			_box(props,at,Vector3(0.65,0.44,0.58),timber)
			_box(props,at+Vector3.UP*0.23,Vector3(0.70,0.07,0.63),cream)
		# A compact event noticeboard with an original club identity.
		if id=="RiverBaseCamp":
			_box(props,Vector3(2.65,2.05,1.0),Vector3(0.10,1.65,0.10),dark)
			_box(props,Vector3(2.65,2.5,1.0),Vector3(1.0,0.68,0.12),teal)
			var label := Label3D.new()
			label.text="FLIGHTLESS\nFREERIDE"
			label.font_size=40
			label.pixel_size=0.007
			label.modulate=CREAM
			label.position=Vector3(2.65,2.5,1.07)
			props.add_child(label)

# Small discoverable shelters, placed only on gentle terrain outside courses.
func _exploration_shelters(data: PeakWorldDefinition) -> void:
	var wood := _material(WOOD)
	var roof := _material(TEAL)
	var snow := _material(CREAM)
	var count := 0
	for z in range(-4000,4001,800):
		for x in [-3600,-800,1200,3600]:
			if count>=12:
				return
			var at := Vector2(x,z)
			if not _clear_site(data,at,100):
				continue
			if PeakRangeTerrain.river_distance(x,z)<350.0:
				continue
			var y := data.terrain_height(x,z)
			if absf(data.terrain_height(x+10,z)-y)>1.5 or absf(data.terrain_height(x,z+10)-y)>1.5:
				continue
			var shelter := Node3D.new()
			shelter.name="TrailShelter%d" % count
			add_child(shelter)
			shelter.position=Vector3(x,y,z)
			_box(shelter,Vector3(0,0.2,0),Vector3(5,0.4,4),wood)
			for dx in [-2.2,2.2]:
				for dz in [-1.7,1.7]:
					_box(shelter,Vector3(dx,1.5,dz),Vector3(0.22,3.0,0.22),wood)
			for side in [-1.0,1.0]:
				var panel := _box(shelter,Vector3(side*1.25,3.25,0),Vector3(2.8,0.22,4.6),roof)
				panel.rotation.z=-side*0.25
				var cap := _box(shelter,Vector3(side*1.25,3.40,0),Vector3(2.8,0.12,4.6),snow)
				cap.rotation.z=-side*0.25
			_box(shelter,Vector3(0,0.75,-1.2),Vector3(3.2,0.22,0.65),wood)
			count+=1

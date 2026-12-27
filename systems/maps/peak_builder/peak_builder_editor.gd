class_name PeakBuilderEditor extends Control
## Internal native Godot workspace. Preview and playtest consume the same world data.
const LIGHTING := preload("res://assets/environments/lighting/alpine_surf.tscn")
const PLAYTEST := "res://scenes/maps/peak_builder/playtest.tscn"
const HUB := "res://scenes/hub/main.tscn"

var data: PeakWorldDefinition
var lane := 0
var module_index := 0
var undo_stack: Array[PeakWorldDefinition] = []
var redo_stack: Array[PeakWorldDefinition] = []
var seed_field: LineEdit
var route_picker: OptionButton
var module_list: ItemList
var template_picker: OptionButton
var inputs: Dictionary = {}
var module_inspector: VBoxContainer
var junction_inspector: VBoxContainer
var junction_fields: Array[SpinBox] = []
var status: Label
var viewport: SubViewport
var preview_root: Node3D
var camera: Camera3D
var mountain: PeakWorldMesh
var spawn_pin: MeshInstance3D
var explore_button: Button
var crest_button: Button
var pending_pick := Vector2.INF
var picked_spawn := Vector3.INF
var yaw := -0.5
var pitch := 0.68
var distance := 650.0
var focus := Vector3(0,65,164)
var map_only := false
var loading := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	data = PeakWorldDefinition.current_world()
	map_only = PeakWorldDefinition.explore_map_only
	if map_only:
		distance=12500.0
		focus=Vector3(0,600,0)
		pitch=1.13
	lane = clampi(PeakWorldDefinition.play_route,0,data.routes.size()-1)
	_build_ui()
	if DisplayServer.get_name() != "headless":
		loading = true
		var loader := PeakLoadingScreen.new()
		add_child(loader)
		await get_tree().process_frame
		await get_tree().process_frame
		_refresh(false)
		await _rebuild_preview(loader)
		await get_tree().physics_frame
		await loader.finish()
		loading = false
	else:
		_refresh()
	_status("Left-click snow to choose an exploration spawn. Right-drag orbit · middle-drag pan · wheel zoom.")

func _button(parent: Node, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _label(parent: Node, title: String, size: int = 16) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size",size)
	parent.add_child(label)
	return label

func _panel(parent: Node, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	parent.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+side,12)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	margin.add_child(column)
	return column

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.055,0.085,0.12)
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer := VBoxContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation",6)
	var header := HBoxContainer.new()
	outer.add_child(header)
	_label(header,"  MOUNTAIN MAP" if map_only else "  PEAK BUILDER",22)
	seed_field = LineEdit.new()
	seed_field.placeholder_text = "Route seed"
	seed_field.custom_minimum_size.x = 130
	header.add_child(seed_field)
	_button(header,"Regenerate route",_generate)
	_button(header,"Random",func(): seed_field.text = str(randi_range(1,DeterministicCourseGenerator.MAX_SEED)))
	_button(header,"Undo",_undo)
	_button(header,"Redo",_redo)
	_button(header,"Save",_save)
	_button(header,"Load",_load)
	_button(header,"Playtest",_play)
	# The public map is a read-only view of the same editor document.
	if map_only:
		for i in range(1,header.get_child_count()):
			(header.get_child(i) as Control).hide()
	explore_button = _button(header,"Explore pin",_explore)
	explore_button.disabled = true
	if map_only:
		_button(header,"Start at Summit",_summit)
		crest_button=_button(header,"Crest freeride",_explore_crest)
	else:
		_button(header,"Overview",_overview)
	_button(header,"Hub",func(): PeakWorldDefinition.working=data.copy_world(); get_tree().change_scene_to_file(HUB))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	var library := _panel(body,220)
	_label(library,"ROUTE / MODULES",18)
	route_picker = OptionButton.new()
	route_picker.item_selected.connect(_select_route)
	library.add_child(route_picker)
	_button(library,"New from seed",_create_course.bind(false))
	_button(library,"New at pin",_create_course.bind(true))
	_button(library,"Glacier transfer at pin",_create_transfer)
	_button(library,"Add showcase",_add_showcase)
	module_list = ItemList.new()
	module_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	module_list.item_selected.connect(_select_module)
	library.add_child(module_list)
	template_picker = OptionButton.new()
	for module in PeakWorldDefinition.builder_templates():
		template_picker.add_item(module.id.replace("_"," ").capitalize())
	library.add_child(template_picker)
	_button(library,"Add template",_add)
	_button(library,"Replace selected",_replace)
	var moves := HBoxContainer.new()
	library.add_child(moves)
	_button(moves,"↑",_move.bind(-1))
	_button(moves,"↓",_move.bind(1))
	_button(moves,"Remove",_remove)

	var container := SubViewportContainer.new()
	container.stretch = true
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.custom_minimum_size = Vector2(280,300)
	body.add_child(container)
	container.gui_input.connect(_preview_input)
	viewport = SubViewport.new()
	viewport.size = Vector2i(640,480)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	preview_root = Node3D.new()
	viewport.add_child(preview_root)
	preview_root.add_child(LIGHTING.instantiate())
	camera = Camera3D.new()
	camera.far = 30000
	preview_root.add_child(camera)
	camera.current = true
	_update_camera()

	var inspector := _panel(body,240)
	module_inspector=VBoxContainer.new()
	module_inspector.add_theme_constant_override("separation",8)
	inspector.add_child(module_inspector)
	_label(module_inspector,"MODULE INSPECTOR",18)
	_property(module_inspector,"length_m","Length (m)",16,36,1)
	_property(module_inspector,"extra_drop","Extra descent (m)",0,5,0.1)
	_property(module_inspector,"bank_delta","Bank rise offset (m)",-1.5,2.5,0.1)
	_property(module_inspector,"width_delta","Half-width offset (m)",-2,2,0.1)
	_property(module_inspector,"lateral","Curvature offset (m)",-5,5,0.1)
	_property(module_inspector,"bias","Bank bias (m)",-1.5,1.5,0.1)
	_button(module_inspector,"Apply parameters",_apply)
	junction_inspector=VBoxContainer.new()
	junction_inspector.add_theme_constant_override("separation",8)
	inspector.add_child(junction_inspector)
	_label(junction_inspector,"FORK SCULPT",18)
	for title in ["Shared approach (m)","Left channel (m)","Right channel (m)"]:
		_label(junction_inspector,title,14)
		var field := SpinBox.new()
		field.min_value=-PeakJunctionProfile.SCULPT_LIMIT
		field.max_value=PeakJunctionProfile.SCULPT_LIMIT
		field.step=PeakJunctionProfile.SCULPT_STEP
		junction_inspector.add_child(field)
		junction_fields.append(field)
	_button(junction_inspector,"Apply fork sculpt",_apply_junction)
	var hint := _label(junction_inspector,"Shared edits affect both race revisions. Channel edits affect only that line.",14)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	junction_inspector.hide()
	_button(inspector,"Validate world",_validate)
	if map_only:
		(library.get_parent().get_parent() as Control).hide()
		(inspector.get_parent().get_parent() as Control).hide()
	status = _label(outer,"",14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _property(parent: Node,key: String,label_text: String,minimum: float,maximum: float,step: float) -> void:
	_label(parent,label_text,14)
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = maximum
	field.step = step
	parent.add_child(field)
	inputs[key] = field

func _status(message: String) -> void:
	status.text = "  "+message

func _refresh(rebuild: bool = true) -> void:
	lane = clampi(lane,0,data.routes.size()-1)
	route_picker.clear()
	for i in range(data.routes.size()):
		var route := data.routes[i]
		route_picker.add_item("%d · %s (%d,%d)" % [i+1,route.display_name() if route.is_terrain_showcase() else ("Frozen Waves" if route.is_frozen_waves() else ("Transfer" if route.is_transfer() else ("Summit" if i<3 else "Line"))),route.anchor.x,route.anchor.y],i)
	seed_field.text = str(data.routes[lane].course_seed) if data.routes[lane].course_seed > 0 else ""
	route_picker.select(lane)
	module_list.clear()
	var modules := data.routes[lane].modules
	module_index = clampi(module_index,0,modules.size()-1)
	for m in modules:
		module_list.add_item(m.id.replace("_"," ").capitalize()+"  ·  %dm" % int(m.length_m))
	module_list.select(module_index)
	if is_instance_valid(crest_button):
		crest_button.disabled=not data.routes.any(func(route): return route.is_frozen_waves())
	_update_inspector()
	if rebuild: _rebuild_preview()

func _update_inspector() -> void:
	var route := data.routes[lane]
	module_inspector.visible=not route.is_junction()
	junction_inspector.visible=route.is_junction()
	for i in range(junction_fields.size()):
		junction_fields[i].value=route.junction_sculpt[i]
	var module := route.modules[module_index]
	var fixed := data.routes[lane].is_junction() or not data.routes[lane].transfer_starts().is_empty() or module.id==IceTunnelModule.ID or module.is_transfer() or data.routes[lane].is_frozen_waves() or module.id in PeakWorldDefinition.FIXED_TEMPLATE_IDS
	var bounds := {"length_m":Vector2(16,36),"extra_drop":Vector2(0,5),"bank_delta":Vector2(-1.5,2.5),
		"width_delta":Vector2(-2,2),"lateral":Vector2(-5,5),"bias":Vector2(-1.5,1.5)}
	for key in inputs:
		var field := inputs[key] as SpinBox
		var value := float(module.get(key))
		var limits: Vector2 = bounds[key]
		field.min_value = minf(limits.x,value) if fixed else limits.x
		field.max_value = maxf(limits.y,value) if fixed else limits.y
		field.value = value
		field.editable = not fixed

func _rebuild_preview(loader: PeakLoadingScreen = null) -> void:
	if is_instance_valid(mountain):
		preview_root.remove_child(mountain)
		mountain.queue_free()
	mountain = PeakWorldMesh.new()
	preview_root.add_child(mountain)
	# Use the same collision as runtime for exact preview picking.
	if loader != null:
		mountain.loading_progress.connect(loader.update_progress)
		await mountain.build_responsive(data,focus,true,true,-1 if map_only else lane,-1 if map_only else module_index)
	else:
		mountain.build(data,true,-1 if map_only else lane,-1 if map_only else module_index,true)
	picked_spawn = Vector3.INF
	pending_pick = Vector2.INF
	explore_button.disabled = true
	if is_instance_valid(spawn_pin):
		spawn_pin.queue_free()
		spawn_pin = null

func _update_camera() -> void:
	camera.near=maxf(0.1,distance*0.0007)
	camera.position = focus + Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	camera.look_at(focus,Vector3.UP)

func _input(_event: InputEvent) -> void:
	if loading:
		get_viewport().set_input_as_handled()

func _preview_input(event: InputEvent) -> void:
	if loading: return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= event.relative.x*0.008
			pitch = clampf(pitch+event.relative.y*0.008,0.12,1.48)
			_update_camera()
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			focus -= camera.global_basis.x*event.relative.x*distance*0.002
			focus += Vector3(0,0,1)*event.relative.y*distance*0.002
			_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			pending_pick = event.position
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(35.0,distance*0.88)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(18000.0,distance*1.14)
			_update_camera()

func _physics_process(_delta: float) -> void:
	if loading or not pending_pick.is_finite():
		return
	var screen := pending_pick
	pending_pick = Vector2.INF
	# Exact triangle vertices can be missed by floating-point ray intersection.
	# A sub-pixel retry keeps pins reliable at shared patch seams.
	var space := preview_root.get_world_3d().direct_space_state
	var hit: Dictionary = {}
	for offset in [Vector2.ZERO,Vector2(0.5,0),Vector2(-0.5,0),Vector2(0,0.5),Vector2(0,-0.5)]:
		var origin := camera.project_ray_origin(screen+offset)
		var direction := camera.project_ray_normal(screen+offset)
		var query := PhysicsRayQueryParameters3D.create(origin,origin+direction*camera.far,2)
		hit = space.intersect_ray(query)
		if not hit.is_empty():
			break
	if hit.is_empty():
		_status("No mountain surface here. Click the snow or ice.")
		return
	picked_spawn = hit.position
	if not is_instance_valid(spawn_pin):
		spawn_pin = MeshInstance3D.new()
		var marker := SphereMesh.new()
		marker.radius = 1.0
		marker.height = 2.0
		spawn_pin.mesh = marker
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(1.0,0.65,0.1)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spawn_pin.material_override = material
		preview_root.add_child(spawn_pin)
	spawn_pin.scale=Vector3.ONE*clampf(distance/120.0,1.0,100.0)
	spawn_pin.position = picked_spawn+Vector3.UP*spawn_pin.scale.y
	explore_button.disabled = false
	_status("Exploration pin · X %dm  Z %dm · Explore pin to spawn here." % [roundi(picked_spawn.x),roundi(picked_spawn.z)])

func _overview() -> void:
	distance=12500.0
	focus=Vector3(0,600,0)
	pitch=1.13
	_update_camera()

func _summit() -> void:
	PeakWorldDefinition.working=data.copy_world()
	PeakWorldDefinition.summit_descent=true
	PeakWorldDefinition.roam_spawn=Vector3.INF
	get_tree().change_scene_to_file(PLAYTEST)

func _explore_crest() -> void:
	for index in range(data.routes.size()):
		if data.routes[index].is_frozen_waves():
			lane=index
			picked_spawn=FrozenWavesFormations.shelf_spawn()
			_explore()
			return

func _explore() -> void:
	if not picked_spawn.is_finite():
		return
	PeakWorldDefinition.working = data.copy_world()
	PeakWorldDefinition.play_route = lane
	PeakWorldDefinition.summit_descent=false
	PeakWorldDefinition.roam_spawn = picked_spawn
	get_tree().change_scene_to_file(PLAYTEST)

func _select_route(index: int) -> void:
	lane = index
	module_index = 0
	_refresh()

func _select_module(index: int) -> void:
	module_index = index
	_update_inspector()
	_rebuild_preview()

func _commit(next: PeakWorldDefinition,message: String) -> void:
	var error := next.validate()
	if not error.is_empty():
		# A rejected edit must not leave the inspector pointing past the old profile.
		module_index = clampi(module_index,0,data.routes[lane].modules.size()-1)
		module_list.select(module_index)
		_update_inspector()
		_status(error)
		return
	undo_stack.append(data.copy_world())
	if undo_stack.size()>32:
		undo_stack.pop_front()
	redo_stack.clear()
	data = next
	PeakWorldDefinition.working = data.copy_world()
	_refresh()
	_status(message)

func _generate() -> void:
	if data.routes[lane].is_frozen_waves() or data.routes[lane].is_junction():
		_status("Protected signature line. Generate a new test line instead.")
		return
	if not seed_field.text.is_valid_int() or seed_field.text.to_int()<1 or seed_field.text.to_int()>DeterministicCourseGenerator.MAX_SEED:
		_status("Enter a seed from 1 to 2147483646.")
		return
	var next := data.regenerate_route(lane,seed_field.text.to_int())
	if next == null:
		_status("Regeneration would exceed this course’s available terrain. Existing route retained.")
		return
	_commit(next,"Regenerated selected test route; other routes and base mountain unchanged.")

func _create_course(use_pin: bool) -> void:
	if not seed_field.text.is_valid_int() or seed_field.text.to_int()<1 or seed_field.text.to_int()>DeterministicCourseGenerator.MAX_SEED:
		_status("Enter a new seed from 1 to 2147483646.")
		return
	if use_pin and not picked_spawn.is_finite():
		_status("Click an unused mountain location first.")
		return
	var location := Vector2(picked_spawn.x,picked_spawn.z) if use_pin else Vector2.INF
	var next := data.create_course(seed_field.text.to_int(),location)
	if next==null:
		_status("Course does not fit: occupied terrain, mountain boundary, or registry limit. Choose another seed or pin.")
		return
	lane = next.routes.size()-1
	module_index = 0
	_commit(next,"New course registered. Existing courses retained.")

func _create_transfer() -> void:
	if not picked_spawn.is_finite() or not seed_field.text.is_valid_int():
		_status("Choose an unused mountain pin and enter a route seed.")
		return
	var next := data.create_transfer_course(seed_field.text.to_int(),Vector2(picked_spawn.x,picked_spawn.z))
	if next == null:
		_status("Transfer does not fit here. Choose another pin.")
		return
	lane = next.routes.size()-1
	module_index = 0
	_commit(next,"Glacier Transfer added to shared terrain.")

func _add_showcase() -> void:
	var next := data.with_showcase()
	if next==null:
		_status("Showcase location is already occupied. Existing routes retained.")
		return
	lane = next.routes.size()-1
	module_index = 0
	_commit(next,"Glacier Transfer showcase registered on Crown Peak.")

func _add() -> void:
	if data.routes[lane].modules.size() >= PeakWorldDefinition.MAX_MODULES:
		_status("V1 supports up to seven modules per route.")
		return
	var next := data.copy_world()
	var m := PeakWorldDefinition.builder_templates()[template_picker.selected]
	next.routes[lane].modules.insert(module_index+1,m)
	module_index += 1
	_commit(next,"Module added and snapped to the course.")

func _replace() -> void:
	if data.routes[lane].is_junction():
		_status("Fork profile is protected. Use bounded fork sculpt instead.")
		return
	var next := data.copy_world()
	next.routes[lane].modules[module_index] = PeakWorldDefinition.builder_templates()[template_picker.selected]
	_commit(next,"Template replaced.")

func _remove() -> void:
	if data.routes[lane].modules.size() <= 1:
		_status("Keep at least one module on each course.")
		return
	var next := data.copy_world()
	next.routes[lane].modules.remove_at(module_index)
	_commit(next,"Module removed.")

func _move(direction: int) -> void:
	var target := module_index+direction
	if target < 0 or target >= data.routes[lane].modules.size():
		return
	var next := data.copy_world()
	var module := next.routes[lane].modules.pop_at(module_index) as ParametricCourseModule
	next.routes[lane].modules.insert(target,module)
	module_index = target
	_commit(next,"Module reordered.")

func _apply_junction() -> void:
	if map_only or not data.routes[lane].is_junction(): return
	var offsets := Vector3(junction_fields[0].value,junction_fields[1].value,junction_fields[2].value)
	var next := data.sculpt_junction(lane,offsets)
	if next==null:
		_status("Fork sculpt rejected. Existing geometry retained.")
		return
	if offsets==data.routes[lane].junction_sculpt:
		_status("No geometry changes.")
		return
	_commit(next,"Fork sculpt applied. Dependent race revisions updated; earlier records retained.")

func _apply() -> void:
	if data.routes[lane].is_frozen_waves():
		_status("Frozen Waves is a fixed authored signature line.")
		return
	var next := data.copy_world()
	var module := next.routes[lane].modules[module_index]
	if module.id==PeakJunctionProfile.ID or module.id==IceTunnelModule.ID or module.id in PeakWorldDefinition.FIXED_TEMPLATE_IDS:
		_status("This advanced module has fixed, tested geometry. Replace it to change profile.")
		return
	if module.is_transfer():
		_status("Glacier Transfer has fixed geometry. Use exact Gentle Glide connectors in a combined route.")
		return
	if not data.routes[lane].transfer_starts().is_empty():
		_status("Gentle Glide connectors use exact geometry in composite transfer routes.")
		return
	for key in inputs:
		module.set(key,(inputs[key] as SpinBox).value)
	_commit(next,"Parameters applied to the live world.")

func _undo() -> void:
	if undo_stack.is_empty():
		_status("Nothing to undo.")
		return
	redo_stack.append(data.copy_world())
	data = undo_stack.pop_back()
	PeakWorldDefinition.working = data.copy_world()
	_refresh()
	_status("Undone.")

func _redo() -> void:
	if redo_stack.is_empty():
		_status("Nothing to redo.")
		return
	undo_stack.append(data.copy_world())
	data = redo_stack.pop_back()
	PeakWorldDefinition.working = data.copy_world()
	_refresh()
	_status("Redone.")

func _validate() -> void:
	var error := data.validate()
	_status("Valid V%d world · %s · %d registered courses" % [data.version,data.fingerprint().left(12),data.routes.size()] if error.is_empty() else error)

func _save() -> void:
	var error := data.save_world()
	_status("Saved editable world to "+PeakWorldDefinition.SAVE_PATH if error==OK else "Save failed: %s" % error_string(error))

func _load() -> void:
	var loaded := PeakWorldDefinition.load_world()
	if loaded == null:
		_status("No valid saved world found.")
		return
	_commit(loaded,"Saved world loaded.")

func _play() -> void:
	PeakWorldDefinition.summit_descent=false
	PeakWorldDefinition.roam_spawn = Vector3.INF
	PeakWorldDefinition.working = data.copy_world()
	PeakWorldDefinition.play_route = lane
	get_tree().change_scene_to_file(PLAYTEST)

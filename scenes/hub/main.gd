extends Node
class_name Main

const EDITOR := "res://scenes/maps/peak_builder/editor.tscn"
const PLAYTEST := "res://scenes/maps/peak_builder/playtest.tscn"
const LAB := "res://scenes/maps/physics_lab.tscn"
const SURF_LAB_V2 := "res://scenes/maps/surf_lab_v2.tscn"
const SHOWCASE := "res://scenes/player/character_showcase.tscn"
var menu: VBoxContainer

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = $CourseSelection/CanvasLayer/RootPanel/VBoxContainer
	_show_home()

func _clear() -> void:
	for child in menu.get_children():
		menu.remove_child(child)
		child.queue_free()

func _heading(title: String) -> void:
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",32)
	menu.add_child(label)

func _button(parent: Node, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(320,56)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _show_home() -> void:
	_clear()
	_heading("PENGUIN PEAKS")
	_button(menu,"Start at Summit",_start_summit).grab_focus()
	_button(menu,"Explore Mountain",_open_map.bind(true))
	_button(menu,"Race",_show_races)
	var builder := _button(menu,"Peak Builder",_open_map.bind(false))
	builder.name = "PeakBuilderButton"
	_button(menu,"Developer Tools",_show_tools)

func _show_races() -> void:
	_clear()
	_heading("MOUNTAIN LINES")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(520,360)
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var world := PeakWorldDefinition.current_world()
	for i in range(world.routes.size()):
		var route := world.routes[i]
		_button(list,"%s  ·  %dm" % [route.display_name(),int(route.length_m())],_race.bind(i))
	_button(menu,"Back",_show_home)

func _show_tools() -> void:
	_clear()
	_heading("DEVELOPER TOOLS")
	_button(menu,"Surf Lab 2.0",_open.bind(SURF_LAB_V2))
	_button(menu,"Legacy Physics Lab",_open.bind(LAB))
	_button(menu,"Penguin Animation Preview",_open.bind(SHOWCASE))
	_button(menu,"Back",_show_home)

func _start_summit() -> void:
	PeakWorldDefinition.explore_map_only = true
	PeakWorldDefinition.summit_descent = true
	PeakWorldDefinition.roam_spawn = Vector3.INF
	_open(PLAYTEST)

func _open_map(read_only: bool) -> void:
	PeakWorldDefinition.explore_map_only = read_only
	_open(EDITOR)

func _race(index: int) -> void:
	PeakWorldDefinition.explore_map_only = true
	PeakWorldDefinition.summit_descent = false
	PeakWorldDefinition.play_route = index
	PeakWorldDefinition.roam_spawn = Vector3.INF
	_open(PLAYTEST)

func _open(path: String) -> void:
	get_tree().change_scene_to_file(path)

class_name PlaytestNavigation extends CanvasLayer
## Local pause overlay. This node alone continues processing while the tree is paused.
const HUB := "res://scenes/hub/main.tscn"
var menu: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	menu = preload("res://scenes/ui/pause_menu.tscn").instantiate()
	add_child(menu)
	var panel := menu.get_node("RootPanel") as PanelContainer
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var stack := panel.get_node("VBoxContainer")
	(stack.get_node("BtnResume") as Button).pressed.connect(_resume)
	(stack.get_node("BtnRestart") as Button).pressed.connect(_restart)
	var courses := stack.get_node("BtnMainMenu") as Button
	courses.text = "Course Selection"
	courses.pressed.connect(_courses)
	(stack.get_node("BtnSettings") as Button).hide()
	menu.hide()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if menu.visible:
			_resume()
		else:
			_pause()

func _pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show()
	(menu.get_node("RootPanel/VBoxContainer/BtnResume") as Button).grab_focus()

func _resume() -> void:
	menu.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _restart() -> void:
	_resume()
	get_tree().reload_current_scene()

func _courses() -> void:
	_resume()
	get_tree().change_scene_to_file(HUB)

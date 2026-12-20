extends Node3D
## Standalone course flow for F6/local playtesting, without unfinished menus.
@onready var penguin: SurfMovementController = $Penguin
@onready var runner: CourseRunner = $CourseRunner
@onready var camera: GameCamera = $GameCamera
var status_label: Label
var speed_label: Label

func _ready() -> void:
	penguin.aim_node = camera
	_build_hud()
	runner.run_finished.connect(_finished)
	$StartGate/Sign.text = "START"
	$FinishGate/Sign.text = "FINISH"

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.1, 0.18, 0.88)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	var name_label := Label.new()
	name_label.text = "MOUNTAIN PASS  /  04"
	name_label.add_theme_font_size_override("font_size", 22)
	stack.add_child(name_label)
	status_label = Label.new()
	status_label.text = "READY — cross the orange start gate"
	stack.add_child(status_label)
	speed_label = Label.new()
	speed_label.add_theme_font_size_override("font_size", 20)
	stack.add_child(speed_label)
	var controls := Label.new()
	controls.text = "WASD · Space jump · F flap · R restart · 1 lab"
	controls.add_theme_font_size_override("font_size", 14)
	stack.add_child(controls)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart") or penguin.global_position.y < -13.0:
		get_tree().reload_current_scene()
		return
	var speed := Vector2(penguin.velocity.x, penguin.velocity.z).length() * 3.6
	speed_label.text = "%05.1f km/h" % speed
	if runner.run_state == CourseRunner.RunState.ACTIVE:
		status_label.text = "RUN  %.2f s" % runner.get_run_time()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_1:
		get_tree().change_scene_to_file("res://scenes/maps/physics_lab.tscn")

func _finished(_course_id: String, time: float, medal: String) -> void:
	status_label.text = "FINISH  %.2f s  /  %s  ·  R retry" % [time, medal.to_upper()]

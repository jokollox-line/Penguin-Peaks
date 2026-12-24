class_name CoursePlay extends Node3D
## Shared local playtest HUD and scene navigation for all six course scenes.
@onready var penguin: SurfMovementController = $Penguin
@onready var runner: CourseRunner = $CourseRunner
@onready var camera: GameCamera = $GameCamera
var status_label: Label
var speed_label: Label
var record_label: Label
var split_label: Label

func _ready() -> void:
	penguin.aim_node = camera
	penguin.get_node("Visuals/VisualsInstance").rotation.y = deg_to_rad(camera.yaw)
	_build_hud()
	runner.run_finished.connect(_finished)
	runner.run_started.connect(_started)
	runner.checkpoint_reached.connect(_split)
	var nav := PlaytestNavigation.new()
	nav.name = "PlaytestNavigation"
	add_child(nav)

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
	name_label.text = runner.course_def.name.to_upper()
	name_label.add_theme_font_size_override("font_size", 22)
	stack.add_child(name_label)
	status_label = Label.new()
	status_label.text = "READY — cross the start gate"
	stack.add_child(status_label)
	speed_label = Label.new()
	speed_label.add_theme_font_size_override("font_size", 20)
	stack.add_child(speed_label)
	record_label = Label.new()
	stack.add_child(record_label)
	split_label = Label.new()
	stack.add_child(split_label)
	record_label.text = "PB —"
	split_label.text = "SPLITS —"
	var controls := Label.new()
	controls.text = "WASD · Space jump · Shift tuck · F flap · R restart · Esc pause / courses"
	controls.add_theme_font_size_override("font_size", 14)
	stack.add_child(controls)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart") or penguin.global_position.y < runner.course_def.out_of_bounds_y or runner.run_state == CourseRunner.RunState.FAILED:
		get_tree().reload_current_scene()
		return
	speed_label.text = "%05.1f km/h" % (Vector2(penguin.velocity.x, penguin.velocity.z).length() * 3.6)
	if runner.run_state == CourseRunner.RunState.ACTIVE:
		status_label.text = "RUN  %.3f s" % runner.get_run_time()
		if not runner.best_record.is_empty():
			record_label.text = "PB %.3f s  |  PEAK %.1f km/h" % [float(runner.best_record.get("time", 0.0)), runner.peak_speed * 3.6]
		else:
			record_label.text = "FIRST RUN  |  PEAK %.1f km/h" % (runner.peak_speed * 3.6)

func _finished(_course_id: String, time: float, medal: String) -> void:
	status_label.text = "FINISH  %.3f s  /  %s  ·  R retry" % [time, medal.to_upper()]
	record_label.text = "%s  |  PEAK %.1f km/h" % ["NEW PERSONAL BEST" if runner.personal_best else "RUN COMPLETE", runner.peak_speed * 3.6]

func _started(_course_id: String) -> void:
	split_label.text = "SPLITS —"
	split_label.modulate = Color.WHITE

func _split(_course_id: String, checkpoint_id: String) -> void:
	var current: float = float(runner.splits.get(checkpoint_id, 0.0))
	var previous: Dictionary = runner.best_record.get("splits", {})
	if previous.has(checkpoint_id):
		var difference: float = current - float(previous[checkpoint_id])
		split_label.text = "CP %s  %.3f s  (%+.3f)" % [checkpoint_id, current, difference]
		split_label.modulate = Color(0.5, 1.0, 0.65) if difference <= 0.0 else Color(1.0, 0.55, 0.45)
	else:
		split_label.text = "CP %s  %.3f s" % [checkpoint_id, current]
		split_label.modulate = Color.WHITE

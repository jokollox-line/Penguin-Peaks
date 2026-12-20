class_name CourseSelectionController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_course_01: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse01"
@onready var btn_course_02: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse02"
@onready var btn_course_03: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse03"
@onready var btn_back: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/BtnBack"

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_course_01.pressed.connect(func(): _on_course_selected("course_01", "easy"))
	btn_course_02.pressed.connect(func(): _on_course_selected("course_02", "hard"))
	btn_course_03.pressed.connect(func(): _on_course_selected("course_03", "insane"))
	btn_back.pressed.connect(func(): ui_manager.show_mountain_selection())

func _on_course_selected(course_id: String, difficulty: String) -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_select")
	ui_manager.show_hud()

	var hud: Node = get_tree().get_root().get_node_or_null("InGameHUD")
	if hud != null and hud.has_method("start_run"):
		hud.start_run(course_id, difficulty)

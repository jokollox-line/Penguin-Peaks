class_name CourseResultsController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_restart: Button = $"/root/CourseResults/RootPanel/VBoxContainer/BtnContainer/BtnRestart"
@onready var btn_mountain: Button = $"/root/CourseResults/RootPanel/VBoxContainer/BtnContainer/BtnMountainSelect"
@onready var btn_main: Button = $"/root/CourseResults/RootPanel/VBoxContainer/BtnContainer/BtnMainMenu"

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_restart.pressed.connect(_on_restart)
	btn_mountain.pressed.connect(_on_mountain)
	btn_main.pressed.connect(_on_main)

func _on_restart() -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_close")
	ui_manager.hide_course_results()
	get_tree().reload_current_scene()

func _on_mountain() -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_close")
	ui_manager.hide_course_results()
	ui_manager.show_mountain_selection()

func _on_main() -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_close")
	ui_manager.hide_course_results()
	ui_manager.show_main_menu()

class_name PauseMenuController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_resume: Button = $"/root/PauseMenu/RootPanel/VBoxContainer/BtnResume"
@onready var btn_restart: Button = $"/root/PauseMenu/RootPanel/VBoxContainer/BtnRestart"
@onready var btn_main_menu: Button = $"/root/PauseMenu/RootPanel/VBoxContainer/BtnMainMenu"
@onready var btn_settings: Button = $"/root/PauseMenu/RootPanel/VBoxContainer/BtnSettings"

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_resume.pressed.connect(func(): ui_manager.hide_pause_menu())
	btn_restart.pressed.connect(_on_restart)
	btn_main_menu.pressed.connect(_on_main_menu)
	btn_settings.pressed.connect(func(): ui_manager.show_settings())

func _on_restart() -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_close")
	ui_manager.hide_pause_menu()
	get_tree().reload_current_scene()

func _on_main_menu() -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_close")
	ui_manager.hide_pause_menu()
	ui_manager.show_main_menu()

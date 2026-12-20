class_name MainMenuController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_start: Button = $"/root/MainMenu/CanvasLayer/RootPanel/VBoxContainer/MenuButtons/BtnStart"
@onready var btn_wardrobe: Button = $"/root/MainMenu/CanvasLayer/RootPanel/VBoxContainer/MenuButtons/BtnWardrobe"
@onready var btn_crates: Button = $"/root/MainMenu/CanvasLayer/RootPanel/VBoxContainer/MenuButtons/BtnCrates"
@onready var btn_leaderboards: Button = $"/root/MainMenu/CanvasLayer/RootPanel/VBoxContainer/MenuButtons/BtnLeaderboards"
@onready var btn_settings: Button = $"/root/MainMenu/CanvasLayer/RootPanel/VBoxContainer/MenuButtons/BtnSettings"
@onready var btn_quit: Button = $"/root/MainMenu/CanvasLayer/RootPanel/VBoxContainer/MenuButtons/BtnQuit"

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_start.pressed.connect(_on_start)
	btn_wardrobe.pressed.connect(func(): ui_manager.show_wardrobe())
	btn_crates.pressed.connect(func(): ui_manager.show_ice_crate_opening())
	btn_leaderboards.pressed.connect(func(): ui_manager.show_leaderboards())
	btn_settings.pressed.connect(func(): ui_manager.show_settings())
	btn_quit.pressed.connect(get_tree().quit)

	if audio_manager != null:
		audio_manager.play_music("main_menu", true)

func _on_start() -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_select")
	ui_manager.show_mountain_selection()

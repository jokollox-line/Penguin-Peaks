class_name MountainSelectionController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_rookie_ridge: Button = $"/root/MountainSelection/CanvasLayer/RootPanel/VBoxContainer/MountainGrid/BtnRookieRidge"
@onready var btn_flipper_forest: Button = $"/root/MountainSelection/CanvasLayer/RootPanel/VBoxContainer/MountainGrid/BtnFlipperForest"
@onready var btn_glacier_valley: Button = $"/root/MountainSelection/CanvasLayer/RootPanel/VBoxContainer/MountainGrid/BtnGlacierValley"
@onready var btn_avalanche_alley: Button = $"/root/MountainSelection/CanvasLayer/RootPanel/VBoxContainer/MountainGrid/BtnAvalancheAlley"
@onready var btn_cloudbreaker: Button = $"/root/MountainSelection/CanvasLayer/RootPanel/VBoxContainer/MountainGrid/BtnCloudbreaker"
@onready var btn_absolute_zero: Button = $"/root/MountainSelection/CanvasLayer/RootPanel/VBoxContainer/MountainGrid/BtnAbsoluteZero"
@onready var btn_back: Button = $"/root/MountainSelection/CanvasLayer/RootPanel/VBoxContainer/BtnBack"

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_rookie_ridge.pressed.connect(func(): _on_mountain_selected("rookie_ridge"))
	btn_flipper_forest.pressed.connect(func(): _on_mountain_selected("flipper_forest"))
	btn_glacier_valley.pressed.connect(func(): _on_mountain_selected("glacier_valley"))
	btn_avalanche_alley.pressed.connect(func(): _on_mountain_selected("avalanche_alley"))
	btn_cloudbreaker.pressed.connect(func(): _on_mountain_selected("cloudbreaker"))
	btn_absolute_zero.pressed.connect(func(): _on_mountain_selected("absolute_zero"))
	btn_back.pressed.connect(func(): ui_manager.show_main_menu())

	_update_mountain_unlocks()

func _on_mountain_selected(mountain_id: String) -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_select")
	ui_manager.show_course_selection(mountain_id)

func _update_mountain_unlocks() -> void:
	if ui_manager == null:
		return
	var gm: Node = get_tree().get_root().get_node_or_null("GameManager")
	if gm != null and gm.has_method("is_mountain_unlocked"):
		btn_flipper_forest.disabled = not gm.is_mountain_unlocked("flipper_forest")
		btn_glacier_valley.disabled = not gm.is_mountain_unlocked("glacier_valley")
		btn_avalanche_alley.disabled = not gm.is_mountain_unlocked("avalanche_alley")
		btn_cloudbreaker.disabled = not gm.is_mountain_unlocked("cloudbreaker")
		btn_absolute_zero.disabled = not gm.is_mountain_unlocked("absolute_zero")

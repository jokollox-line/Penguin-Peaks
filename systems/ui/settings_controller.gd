class_name SettingsController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_back: Button = $"/root/Settings/RootPanel/VBoxContainer/BtnBack"
@onready var music_slider: HSlider = $"/root/Settings/RootPanel/VBoxContainer/VolumeSection/MusicVolumeRow/MusicVolumeSlider"
@onready var sfx_slider: HSlider = $"/root/Settings/RootPanel/VBoxContainer/VolumeSection/SFXVolumeRow/SFXVolumeSlider"
@onready var ambience_slider: HSlider = $"/root/Settings/RootPanel/VBoxContainer/VolumeSection/AmbienceVolumeRow/AmbienceVolumeSlider"
@onready var ui_slider: HSlider = $"/root/Settings/RootPanel/VBoxContainer/VolumeSection/UIVolumeRow/UIVolumeSlider"
@onready var reduced_motion_check: CheckButton = $"/root/Settings/RootPanel/VBoxContainer/VolumeSection/ReducedMotionRow/ReducedMotionCheck"

var game_camera: GameCamera

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	# Find GameCamera in the scene tree
	game_camera = _find_game_camera()

	btn_back.pressed.connect(func(): ui_manager.show_main_menu())

	music_slider.value_changed.connect(func(val): audio_manager.set_music_volume(val))
	sfx_slider.value_changed.connect(func(val): audio_manager.set_sfx_volume(val))
	ambience_slider.value_changed.connect(func(val): audio_manager.set_ambience_volume(val))
	ui_slider.value_changed.connect(func(val): audio_manager.set_ui_volume(val))

	music_slider.value = audio_manager.get_music_volume()
	sfx_slider.value = audio_manager.get_sfx_volume()
	ambience_slider.value = audio_manager.get_ambience_volume()
	ui_slider.value = audio_manager.get_ui_volume()

	# Reduced motion
	if game_camera != null:
		reduced_motion_check.button_pressed = game_camera.reduced_motion
	reduced_motion_check.toggled.connect(func(enabled: bool): _on_reduced_motion_toggled(enabled))

func _find_game_camera() -> GameCamera:
	var root: Node = get_tree().get_root()
	for i in range(root.get_child_count()):
		var result: GameCamera = _find_game_camera_recursive(root.get_child(i))
		if result != null:
			return result
	return null

func _find_game_camera_recursive(node: Node) -> GameCamera:
	if node is GameCamera:
		return node as GameCamera
	for i in range(node.get_child_count()):
		var result: GameCamera = _find_game_camera_recursive(node.get_child(i))
		if result != null:
			return result
	return null

func _on_reduced_motion_toggled(enabled: bool) -> void:
	if game_camera != null:
		game_camera.reduced_motion = enabled

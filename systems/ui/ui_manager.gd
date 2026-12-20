class_name UIManager extends Node

var audio_manager: AudioManager
var scene_transition: SceneTransition

# UI scene paths
const SCENE_MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"
const SCENE_MOUNTAIN_SELECTION: String = "res://scenes/ui/mountain_selection.tscn"
const SCENE_COURSE_SELECTION: String = "res://scenes/ui/course_selection.tscn"
const SCENE_HUD: String = "res://scenes/ui/in_game_hud.tscn"
const SCENE_PAUSE_MENU: String = "res://scenes/ui/pause_menu.tscn"
const SCENE_COURSE_RESULTS: String = "res://scenes/ui/course_results.tscn"
const SCENE_LEADERBOARDS: String = "res://scenes/ui/leaderboards.tscn"
const SCENE_WARDROBE: String = "res://scenes/ui/wardrobe.tscn"
const SCENE_ICE_CRATE: String = "res://scenes/ui/ice_crate_opening.tscn"
const SCENE_SETTINGS: String = "res://scenes/ui/settings.tscn"

var current_ui_scene: Node = null
var pause_menu_instance: Node = null
var results_overlay_instance: Node = null
var is_paused: bool = false
var current_mountain_id: String = ""

func _ready() -> void:
	# AudioManager should be autoloaded; if not, find it
	if audio_manager == null:
		var root: Node = get_tree().get_root()
		audio_manager = root.get_node_or_null("AudioManager")

	# SceneTransition should be autoloaded
	if scene_transition == null:
		var root2: Node = get_tree().get_root()
		scene_transition = root2.get_node_or_null("SceneTransition")

func show_main_menu() -> void:
	audio_manager.play_ui("menu_open")
	_load_ui_scene(SCENE_MAIN_MENU)

func show_mountain_selection() -> void:
	audio_manager.play_ui("menu_open")
	_load_ui_scene(SCENE_MOUNTAIN_SELECTION)

func show_course_selection(mountain_id: String = "") -> void:
	audio_manager.play_ui("menu_open")
	current_mountain_id = mountain_id
	_load_ui_scene(SCENE_COURSE_SELECTION)

func show_wardrobe() -> void:
	audio_manager.play_ui("menu_open")
	_load_ui_scene(SCENE_WARDROBE)

func show_ice_crate_opening() -> void:
	audio_manager.play_ui("menu_open")
	_load_ui_scene(SCENE_ICE_CRATE)

func show_leaderboards() -> void:
	audio_manager.play_ui("menu_open")
	_load_ui_scene(SCENE_LEADERBOARDS)

func show_settings() -> void:
	audio_manager.play_ui("menu_open")
	_load_ui_scene(SCENE_SETTINGS)

func show_hud() -> void:
	audio_manager.play_ui("menu_open")
	_load_ui_scene(SCENE_HUD)

func show_pause_menu() -> void:
	if is_paused:
		return
	is_paused = true
	audio_manager.play_ui("menu_open")
	var pause_scene: PackedScene = load(SCENE_PAUSE_MENU)
	pause_menu_instance = pause_scene.instantiate()
	add_child(pause_menu_instance)

	# Wire up pause menu buttons
	var btn_resume: Button = pause_menu_instance.get_node_or_null("RootPanel/VBoxContainer/BtnResume")
	var btn_restart: Button = pause_menu_instance.get_node_or_null("RootPanel/VBoxContainer/BtnRestart")
	var btn_main_menu: Button = pause_menu_instance.get_node_or_null("RootPanel/VBoxContainer/BtnMainMenu")
	var btn_settings: Button = pause_menu_instance.get_node_or_null("RootPanel/VBoxContainer/BtnSettings")

	if btn_resume != null:
		btn_resume.pressed.connect(_on_resume)
	if btn_restart != null:
		btn_restart.pressed.connect(_on_restart_from_pause)
	if btn_main_menu != null:
		btn_main_menu.pressed.connect(_on_main_menu_from_pause)
	if btn_settings != null:
		btn_settings.pressed.connect(show_settings)

func hide_pause_menu() -> void:
	if pause_menu_instance != null:
		pause_menu_instance.queue_free()
		pause_menu_instance = null
	is_paused = false

func show_course_results(course_id: String, time: float, medal: String, fish_awarded: int, pb: float) -> void:
	audio_manager.play_ui("run_complete")
	var results_scene: PackedScene = load(SCENE_COURSE_RESULTS)
	results_overlay_instance = results_scene.instantiate()
	add_child(results_overlay_instance)

	# Wire up results data
	var time_label: Label = results_overlay_instance.get_node_or_null("RootPanel/VBoxContainer/TimeValueLabel")
	var pb_label: Label = results_overlay_instance.get_node_or_null("RootPanel/VBoxContainer/PBValueLabel")
	var medal_label: Label = results_overlay_instance.get_node_or_null("RootPanel/VBoxContainer/MedalLabel")
	var fish_label: Label = results_overlay_instance.get_node_or_null("RootPanel/VBoxContainer/FishAwardedLabel")

	if time_label != null:
		time_label.text = _format_time(time)
	if pb_label != null:
		pb_label.text = _format_time(pb) if pb > 0 else "—"
	if medal_label != null:
		medal_label.text = medal.to_upper() + " Medal" if medal != "None" else "No Medal"
		if medal == "Platinum":
			medal_label.theme_overrides.custom_colors.font_color = Color(0.89, 0.89, 0.88, 1.0)
		elif medal == "Gold":
			medal_label.theme_overrides.custom_colors.font_color = Color(1.0, 0.85, 0.0, 1.0)
		elif medal == "Silver":
			medal_label.theme_overrides.custom_colors.font_color = Color(0.75, 0.75, 0.75, 1.0)
		elif medal == "Bronze":
			medal_label.theme_overrides.custom_colors.font_color = Color(0.8, 0.5, 0.2, 1.0)
		else:
			medal_label.theme_overrides.custom_colors.font_color = Color(0.6, 0.65, 0.7, 1.0)
	if fish_label != null:
		fish_label.text = "+ %d Fish" % [fish_awarded]

	# Wire up result buttons
	var btn_restart: Button = results_overlay_instance.get_node_or_null("RootPanel/VBoxContainer/BtnContainer/BtnRestart")
	var btn_mountain: Button = results_overlay_instance.get_node_or_null("RootPanel/VBoxContainer/BtnContainer/BtnMountainSelect")
	var btn_main: Button = results_overlay_instance.get_node_or_null("RootPanel/VBoxContainer/BtnContainer/BtnMainMenu")

	if btn_restart != null:
		btn_restart.pressed.connect(_on_restart_from_results)
	if btn_mountain != null:
		btn_mountain.pressed.connect(_on_mountain_from_results)
	if btn_main != null:
		btn_main.pressed.connect(_on_main_from_results)

func hide_course_results() -> void:
	if results_overlay_instance != null:
		results_overlay_instance.queue_free()
		results_overlay_instance = null

func hide_all_overlays() -> void:
	hide_pause_menu()
	hide_course_results()

func _load_ui_scene(path: String) -> void:
	# Clear any existing UI scene
	if current_ui_scene != null:
		current_ui_scene.queue_free()
		current_ui_scene = null

	# Load and instance the new scene
	var scene: PackedScene = load(path)
	current_ui_scene = scene.instantiate()
	add_child(current_ui_scene)

func _format_time(seconds: float) -> String:
	var minutes: int = int(seconds / 60.0)
	var secs: int = int(seconds) % 60
	var centis: int = int((seconds - int(seconds)) * 100)
	return "%d:%02d.%02d" % [minutes, secs, centis]

# --- Pause menu callbacks ---

func _on_resume() -> void:
	audio_manager.play_ui("menu_close")
	hide_pause_menu()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_restart_from_pause() -> void:
	audio_manager.play_ui("menu_close")
	hide_pause_menu()
	get_tree().reload_current_scene()

func _on_main_menu_from_pause() -> void:
	audio_manager.play_ui("menu_close")
	hide_pause_menu()
	show_main_menu()

# --- Results callbacks ---

func _on_restart_from_results() -> void:
	audio_manager.play_ui("menu_close")
	hide_course_results()
	get_tree().reload_current_scene()

func _on_mountain_from_results() -> void:
	audio_manager.play_ui("menu_close")
	hide_course_results()
	show_mountain_selection()

func _on_main_from_results() -> void:
	audio_manager.play_ui("menu_close")
	hide_course_results()
	show_main_menu()

# --- Input handling ---

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if is_paused:
			_on_resume()
		elif results_overlay_instance == null:
			show_pause_menu()

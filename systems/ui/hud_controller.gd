class_name HUDController extends Node

var game_manager: GameManager
var audio_manager: AudioManager

@onready var timer_label: Label = $"/root/InGameHUD/HUDContainer/TopBar/TimerContainer/TimerLabel"
@onready var speed_label: Label = $"/root/InGameHUD/HUDContainer/TopBar/SpeedContainer/SpeedLabel"
@onready var course_label: Label = $"/root/InGameHUD/HUDContainer/TopBar/CourseNameLabel"
@onready var difficulty_label: Label = $"/root/InGameHUD/HUDContainer/TopBar/DifficultyLabel"
@onready var pb_label: Label = $"/root/InGameHUD/HUDContainer/MidBar/PersonalBestLabel"
@onready var medal_label: Label = $"/root/InGameHUD/HUDContainer/MidBar/MedalIndicator"
@onready var fish_label: Label = $"/root/InGameHUD/HUDContainer/BottomBar/FishCounter/FishLabel"

var current_course_id: String = ""
var current_difficulty: String = ""
var run_start_time: float = 0.0
var run_active: bool = false
var personal_best: float = INF

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if game_manager == null:
		game_manager = root.get_node_or_null("GameManager") as GameManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	if game_manager != null:
		game_manager.fish_changed.connect(_on_fish_changed)
	_update_fish_display()

func start_run(course_id: String, difficulty: String) -> void:
	current_course_id = course_id
	current_difficulty = difficulty
	run_start_time = Time.get_ticks_msec() / 1000.0
	run_active = true

	course_label.text = course_id
	difficulty_label.text = difficulty.to_upper()
	personal_best = game_manager.get_best_time(course_id, difficulty)
	if personal_best < INF:
		pb_label.text = "PB: %s" % [_format_time(personal_best)]
	else:
		pb_label.text = "PB: —"
	medal_label.text = ""

	fish_label.text = "0"
	if audio_manager != null:
		audio_manager.play_music("surf_run", true)

func end_run(time: float, medal: String, fish_awarded: int) -> void:
	run_active = false
	if audio_manager != null:
		audio_manager.stop_music()

	if medal != "None":
		medal_label.text = medal.to_upper() + " MEDAL"
		if medal == "Platinum":
			medal_label.theme_overrides.custom_colors.font_color = Color(0.89, 0.89, 0.88, 1.0)
		elif medal == "Gold":
			medal_label.theme_overrides.custom_colors.font_color = Color(1.0, 0.85, 0.0, 1.0)
		elif medal == "Silver":
			medal_label.theme_overrides.custom_colors.font_color = Color(0.75, 0.75, 0.75, 1.0)
		elif medal == "Bronze":
			medal_label.theme_overrides.custom_colors.font_color = Color(0.8, 0.5, 0.2, 1.0)
	else:
		medal_label.text = ""

	if fish_awarded > 0:
		fish_label.text = "+ %d" % [fish_awarded]
		if audio_manager != null:
			audio_manager.play_ui("reward_earned")

func update(delta: float) -> void:
	if not run_active:
		return

	var elapsed: float = Time.get_ticks_msec() / 1000.0 - run_start_time
	timer_label.text = _format_time(elapsed)

func update_speed(speed: float) -> void:
	var kmh: int = int(speed * 0.036)
	speed_label.text = "%d km/h" % [kmh]

	if speed > 1500.0:
		if audio_manager != null:
			audio_manager.play_sfx("wind_high")
	elif speed > 1000.0:
		if audio_manager != null:
			audio_manager.play_sfx("wind_med")
	elif speed > 500.0:
		if audio_manager != null:
			audio_manager.play_sfx("wind_low")

func _on_fish_changed(amount: int) -> void:
	_update_fish_display()

func _update_fish_display() -> void:
	if fish_label != null and game_manager != null:
		fish_label.text = str(game_manager.get_fish())

func _format_time(seconds: float) -> String:
	var minutes: int = int(seconds / 60.0)
	var secs: int = int(seconds) % 60
	var centis: int = int((seconds - int(seconds)) * 100)
	return "%d:%02d.%02d" % [minutes, secs, centis]

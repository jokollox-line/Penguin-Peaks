class_name CourseSelectionController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var mountain_title_label: Label = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/MountainTitleLabel"
@onready var btn_course_01: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse01"
@onready var btn_course_02: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse02"
@onready var btn_course_03: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse03"
@onready var btn_course_04: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse04"
@onready var btn_course_05: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse05"
@onready var btn_course_06: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid/BtnCourse06"
@onready var btn_back: Button = $"/root/CourseSelection/CanvasLayer/RootPanel/VBoxContainer/BtnBack"

# Mountain display names
var mountain_names: Dictionary = {
	"rookie_ridge": "Rookie Ridge",
	"flipper_forest": "Flipper Forest",
	"glacier_valley": "Glacier Valley",
	"absolute_zero": "Absolute Zero",
	"avalanche_alley": "Avalanche Alley",
	"cloudbreaker": "Cloudbreaker",
	"crown_peak": "Crown Peak",
}

# Course → mountain mapping
var course_mountain: Dictionary = {
	"course_01": "rookie_ridge",
	"course_02": "glacier_valley",
	"course_03": "absolute_zero",
	"course_04": "crown_peak",
	"course_05": "flipper_forest",
	"course_06": "glacier_valley",
}

# Course button references by course_id
var course_buttons: Dictionary = {}

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	course_buttons = {
		"course_01": btn_course_01,
		"course_02": btn_course_02,
		"course_03": btn_course_03,
		"course_04": btn_course_04,
		"course_05": btn_course_05,
		"course_06": btn_course_06,
	}

	btn_course_01.pressed.connect(func(): _on_course_selected("course_01", "easy"))
	btn_course_02.pressed.connect(func(): _on_course_selected("course_02", "hard"))
	btn_course_03.pressed.connect(func(): _on_course_selected("course_03", "insane"))
	btn_course_04.pressed.connect(func(): _on_course_selected("course_04", "medium"))
	btn_course_05.pressed.connect(func(): _on_course_selected("course_05", "normal"))
	btn_course_06.pressed.connect(func(): _on_course_selected("course_06", "hard"))
	btn_back.pressed.connect(func(): ui_manager.show_mountain_selection())

	_update_title_and_buttons()

func _update_title_and_buttons() -> void:
	var mountain_id: String = ui_manager.current_mountain_id if ui_manager != null else ""
	var mountain_name: String = mountain_names[mountain_id] if mountain_names.has(mountain_id) else "Courses"
	mountain_title_label.text = mountain_name

	var gm: Node = get_tree().get_root().get_node_or_null("GameManager")
	for course_id in course_buttons.keys():
		var btn: Button = course_buttons[course_id]
		var mtn: String = course_mountain[course_id] if course_mountain.has(course_id) else ""
		var unlocked: bool = true
		if mtn != "" and gm != null and gm.has_method("is_mountain_unlocked"):
			unlocked = gm.is_mountain_unlocked(mtn)
		btn.disabled = not unlocked

func _on_course_selected(course_id: String, difficulty: String) -> void:
	if audio_manager != null:
		audio_manager.play_ui("menu_select")
	ui_manager.show_hud()

	var hud: Node = get_tree().get_root().get_node_or_null("InGameHUD")
	if hud != null and hud.has_method("start_run"):
		hud.start_run(course_id, difficulty)

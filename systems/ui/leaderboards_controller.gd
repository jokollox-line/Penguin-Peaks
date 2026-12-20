class_name LeaderboardsController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_back: Button = $"/root/Leaderboards/RootPanel/VBoxContainer/BtnBack"
@onready var course_selector: OptionButton = $"/root/Leaderboards/RootPanel/VBoxContainer/CourseSelector"

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_back.pressed.connect(func(): ui_manager.show_main_menu())

	course_selector.add_item("First Flight — Easy (course_01)")
	course_selector.add_item("Cold Rush — Hard (course_02)")
	course_selector.add_item("Against Gravity — Insane (course_03)")

	_load_leaderboard(0)

	course_selector.item_selected.connect(func(idx: int): _on_course_changed(idx))

func _on_course_changed(index: int) -> void:
	_load_leaderboard(index)

func _load_leaderboard(course_index: int) -> void:
	var list: VBoxContainer = $"/root/Leaderboards/RootPanel/VBoxContainer/ScrollContainer/LeaderboardList"
	var children: Array = list.get_children()
	for child in children:
		if child.name != "EmptyLabel":
			child.queue_free()

	var gm: Node = get_tree().get_root().get_node_or_null("GameManager")
	if gm == null:
		return

	var course_ids: Array = ["course_01", "course_02", "course_03"]
	if course_index >= course_ids.size():
		return

	var course_id: String = course_ids[course_index]
	var difficulties: Array = ["easy", "hard", "insane"]

	var any_record: bool = false
	for diff in difficulties:
		var best: float = gm.get_best_time(course_id, diff)
		if best < INF:
			any_record = true
			_add_entry(list, "%s — %s" % [course_id, diff.upper()], best)

	var empty_label: Label = list.get_node_or_null("EmptyLabel")
	if empty_label != null:
		empty_label.visible = any_record

func _add_entry(list: VBoxContainer, label_text: String, time: float) -> void:
	var entry: PanelContainer = PanelContainer.new()
	entry.theme_overrides.styles.panel = load("res://resources/ui/stylebox_panel_normal.tres")
	entry.custom_minimum_size = Vector2(400, 40)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.custom_constants.separation = 20
	entry.add_child(hbox)

	var pos_label: Label = Label.new()
	pos_label.text = "1."
	pos_label.theme_overrides.custom_fonts.font_size = 18
	hbox.add_child(pos_label)

	var name_label: Label = Label.new()
	name_label.text = label_text
	name_label.theme_overrides.custom_fonts.font_size = 18
	name_label.theme_overrides.custom_colors.font_color = Color(0.93, 0.93, 0.93, 1.0)
	hbox.add_child(name_label)

	var time_label: Label = Label.new()
	time_label.text = _format_time(time)
	time_label.theme_overrides.custom_fonts.font_size = 18
	time_label.theme_overrides.custom_colors.font_color = Color(0.0, 0.67, 0.76, 1.0)
	hbox.add_child(time_label)

	list.add_child(entry)

func _format_time(seconds: float) -> String:
	var minutes: int = int(seconds / 60.0)
	var secs: int = int(seconds) % 60
	var centis: int = int((seconds - int(seconds)) * 100)
	return "%d:%02d.%02d" % [minutes, secs, centis]

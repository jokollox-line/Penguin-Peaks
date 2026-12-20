class_name IceCrateOpeningController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_open: Button = $"/root/IceCrateOpening/RootPanel/VBoxContainer/OpenBtn"
@onready var btn_continue: Button = $"/root/IceCrateOpening/RootPanel/VBoxContainer/BtnContinue"
@onready var crate_type_label: Label = $"/root/IceCrateOpening/RootPanel/VBoxContainer/CrateTypeLabel"
@onready var rarity_label: Label = $"/root/IceCrateOpening/RootPanel/VBoxContainer/ResultContainer/RarityLabel"
@onready var reward_label: Label = $"/root/IceCrateOpening/RootPanel/VBoxContainer/ResultContainer/RewardLabel"
@onready var duplicate_notice: Label = $"/root/IceCrateOpening/RootPanel/VBoxContainer/ResultContainer/DuplicateNotice"
@onready var fish_label: Label = $"/root/IceCrateOpening/RootPanel/VBoxContainer/FishLabel"

var current_crate_type: String = "snow_crate"
var crate_opening: bool = false

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_open.pressed.connect(_on_open_crate)
	btn_continue.pressed.connect(_on_continue)

	crate_type_label.text = "Snow Crate"
	btn_continue.disabled = true

	_update_fish_display()

func _on_open_crate() -> void:
	if crate_opening:
		return
	crate_opening = true
	btn_open.disabled = true
	btn_continue.disabled = true

	var opener_node: Node = get_tree().get_root().get_node_or_null("CrateOpener")
	var opener: CrateOpener
	if opener_node != null and opener_node.has_method("open_crate"):
		opener = opener_node as CrateOpener
	else:
		opener = CrateOpener.new()
		add_child(opener)

	var crate_def: CrateDefinition = load("res://resources/crates/snow_crate.tres")
	var result: Dictionary = opener.open_crate(current_crate_type, crate_def)

	if result.size() > 0:
		_show_result(result)

	if audio_manager != null:
		audio_manager.play_ui("crate_open")
	crate_opening = false
	btn_open.disabled = false
	btn_continue.disabled = false

	_update_fish_display()

func _show_result(result: Dictionary) -> void:
	var result_container: PanelContainer = $"/root/IceCrateOpening/RootPanel/VBoxContainer/ResultContainer"
	result_container.visible = true

	var rarity: String = result.get("rarity", "Common")
	var reward_id: String = result.get("reward_id", "")
	var is_duplicate: bool = result.get("duplicate", false)
	var fallback_fish: int = result.get("fallback_fish", 0)

	if rarity == "Legendary":
		rarity_label.theme_overrides.custom_colors.font_color = Color(0.8, 0.4, 1.0, 1.0)
	elif rarity == "Epic":
		rarity_label.theme_overrides.custom_colors.font_color = Color(0.6, 0.4, 1.0, 1.0)
	elif rarity == "Rare":
		rarity_label.theme_overrides.custom_colors.font_color = Color(0.4, 0.6, 1.0, 1.0)
	elif rarity == "Uncommon":
		rarity_label.theme_overrides.custom_colors.font_color = Color(0.4, 0.8, 1.0, 1.0)
	else:
		rarity_label.theme_overrides.custom_colors.font_color = Color(0.6, 0.65, 0.7, 1.0)

	rarity_label.text = rarity.to_upper()
	reward_label.text = _to_title_case(reward_id.replace("_", " "))

	if is_duplicate:
		duplicate_notice.visible = true
		duplicate_notice.text = "Already owned! + %d Fish instead." % [fallback_fish]
		if audio_manager != null:
			audio_manager.play_ui("crate_duplicate")
	else:
		duplicate_notice.visible = false
		if audio_manager != null:
			audio_manager.play_ui("crate_reward")

func _to_title_case(text: String) -> String:
	var words: Array = text.split(" ")
	var result: Array = []
	for word in words:
		if word.length() > 0:
			result.push_back(word[0].to_upper() + word.substr(1, word.length() - 1).to_lower())
		else:
			result.push_back(word)
	var result_str: String = ""
	for i in range(result.size()):
		if i > 0:
			result_str += " "
		result_str += result[i]
	return result_str

func _on_continue() -> void:
	var result_container: PanelContainer = $"/root/IceCrateOpening/RootPanel/VBoxContainer/ResultContainer"
	result_container.visible = false
	btn_continue.disabled = true
	_update_fish_display()

func _update_fish_display() -> void:
	var gm: Node = get_tree().get_root().get_node_or_null("GameManager")
	if gm != null and gm.has_method("get_fish"):
		fish_label.text = "Fish: %d" % [gm.get_fish()]

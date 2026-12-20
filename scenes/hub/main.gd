extends Node

# Main game entry scene.
# Boots the application state and scene transition systems.
# Serves as course selection hub for the prototype.

class_name Main

var game_manager: GameManager
var scene_transition: SceneTransition
var ui_manager: UIManager
var audio_manager: AudioManager
var crate_opener: CrateOpener

const COURSE_01: String = "res://scenes/maps/course_01_first_flight.tscn"
const COURSE_02: String = "res://scenes/maps/course_02_cold_rush.tscn"
const COURSE_03: String = "res://scenes/maps/course_03_against_gravity.tscn"

func _ready() -> void:
	_boot.call_deferred()

func _boot() -> void:
	_ensure_managers()

	print("Penguin Peaks — main scene loaded")
	game_manager.state_changed.connect(_on_state_changed)
	print("Press 1, 2, or 3 to start a course. R to restart current scene.")
	ui_manager.show_main_menu()

func _ensure_managers() -> void:
	var root: Node = get_tree().get_root()

	if root.get_node_or_null("GameManager") == null:
		var gm: GameManager = GameManager.new()
		gm.name = "GameManager"
		root.add_child(gm)
	game_manager = root.get_node("GameManager") as GameManager

	if root.get_node_or_null("SceneTransition") == null:
		var st: SceneTransition = SceneTransition.new()
		st.name = "SceneTransition"
		root.add_child(st)
	scene_transition = root.get_node("SceneTransition") as SceneTransition

	if root.get_node_or_null("AudioManager") == null:
		var am: AudioManager = AudioManager.new()
		am.name = "AudioManager"
		root.add_child(am)
	audio_manager = root.get_node("AudioManager") as AudioManager

	if root.get_node_or_null("UIManager") == null:
		var um: UIManager = UIManager.new()
		um.name = "UIManager"
		root.add_child(um)
	ui_manager = root.get_node("UIManager") as UIManager

	if root.get_node_or_null("CrateOpener") == null:
		var co: CrateOpener = CrateOpener.new()
		co.name = "CrateOpener"
		root.add_child(co)
	crate_opener = root.get_node("CrateOpener") as CrateOpener

func _on_state_changed(new_state: int) -> void:
	print("State changed: %d" % [new_state])

func _input(event: InputEvent) -> void:
	if scene_transition == null:
		return
	if event.is_action_pressed("restart"):
		scene_transition.reload_current_scene()
		return
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				scene_transition.change_scene(COURSE_01)
			KEY_2:
				scene_transition.change_scene(COURSE_02)
			KEY_3:
				scene_transition.change_scene(COURSE_03)

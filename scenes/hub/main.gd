extends Node
## Prototype entry: unlock every existing course for QA without changing progression data.
class_name Main

const LAB := "res://scenes/maps/physics_lab.tscn"
const SHOWCASE := "res://scenes/player/character_showcase.tscn"

@onready var grid: GridContainer = $CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var files := DirAccess.get_files_at("res://resources/courses")
	var index := 0
	for file in files:
		if file.begins_with("course_") and file.ends_with(".tres"):
			var definition := load("res://resources/courses/" + file) as CourseDefinition
			if definition == null or not ResourceLoader.exists(definition.scene_path):
				continue
			index += 1
			var button := grid.get_node_or_null("BtnCourse%02d" % index) as Button
			if button == null:
				button = Button.new()
				grid.add_child(button)
			button.disabled = false
			button.text = "%02d  ·  %s  —  %s" % [index, definition.name, definition.difficulty]
			button.pressed.connect(_open.bind(definition.scene_path))
	var stack := grid.get_parent()
	(stack.get_node("BtnBack") as Button).pressed.connect(_open.bind(LAB))
	(stack.get_node("BtnShowcase") as Button).pressed.connect(_open.bind(SHOWCASE))
	(grid.get_child(0) as Button).grab_focus()

func _open(path: String) -> void:
	get_tree().change_scene_to_file(path)

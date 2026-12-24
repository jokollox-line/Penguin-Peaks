extends Node
## Prototype entry: unlock every existing course for QA without changing progression data.
class_name Main

const LAB := "res://scenes/maps/physics_lab.tscn"
const SHOWCASE := "res://scenes/player/character_showcase.tscn"

@onready var grid: GridContainer = $CourseSelection/CanvasLayer/RootPanel/VBoxContainer/CourseGrid

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DeterministicCourseGenerator.selected_seed = DeterministicCourseGenerator.OFFICIAL_SEED
	DeterministicCourseGenerator.practice = false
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
				button.name = "BtnCourse%02d" % index
				button.custom_minimum_size = Vector2(300, 66)
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				button.add_theme_font_size_override("font_size", 20)
				grid.add_child(button)
			button.disabled = false
			button.text = "%02d  ·  %s  —  %s" % [index, definition.name, definition.difficulty]
			button.pressed.connect(_open.bind(definition.scene_path))
	var stack := grid.get_parent()
	grid.add_theme_constant_override("v_separation", 12)
	stack.add_theme_constant_override("separation", 12)
	var seed_row := HBoxContainer.new()
	seed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var seed_field := LineEdit.new()
	seed_field.name = "PracticeSeed"
	seed_field.placeholder_text = "Seed 1–2147483646"
	seed_field.custom_minimum_size.x = 265
	seed_field.text = str(DeterministicCourseGenerator.OFFICIAL_SEED)
	seed_row.add_child(seed_field)
	var random_button := Button.new()
	random_button.text = "Random seed"
	random_button.pressed.connect(func(): seed_field.text = str(randi_range(1, DeterministicCourseGenerator.MAX_SEED)))
	seed_row.add_child(random_button)
	var practice_button := Button.new()
	practice_button.text = "Practice this seed"
	practice_button.pressed.connect(func():
		if not seed_field.text.is_valid_int() or seed_field.text.to_int() < 1 or seed_field.text.to_int() > DeterministicCourseGenerator.MAX_SEED:
			seed_field.text = ""
			seed_field.grab_focus()
			return
		DeterministicCourseGenerator.selected_seed = seed_field.text.to_int()
		DeterministicCourseGenerator.practice = true
		_open("res://scenes/maps/course_07_rookie_ridge.tscn")
	)
	seed_row.add_child(practice_button)
	var builder_button := Button.new()
	builder_button.name = "PeakBuilderButton"
	builder_button.text = "Peak Builder"
	builder_button.pressed.connect(_open.bind("res://scenes/maps/peak_builder/editor.tscn"))
	seed_row.add_child(builder_button)
	stack.add_child(seed_row)
	stack.move_child(seed_row, grid.get_index()+1)
	(stack.get_node("BtnBack") as Button).pressed.connect(_open.bind(LAB))
	(stack.get_node("BtnShowcase") as Button).pressed.connect(_open.bind(SHOWCASE))
	(grid.get_child(0) as Button).grab_focus()

func _open(path: String) -> void:
	get_tree().change_scene_to_file(path)

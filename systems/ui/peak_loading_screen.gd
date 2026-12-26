class_name PeakLoadingScreen extends CanvasLayer
## Stage progress is supplied only by completed world-build work.
const ART := preload("res://assets/ui/loading/summit.webp")
var progress := 0.0
var displayed_progress := 0.0
var panel: Control
var artwork: TextureRect
var reveal: ShaderMaterial
var stage_label: Label
var percent: Label
var bar: ProgressBar

func _ready() -> void:
	layer = 100
	panel = Control.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Color("#132f40")
	panel.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	artwork = TextureRect.new()
	artwork.texture = ART
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	panel.add_child(artwork)
	artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float progress : hint_range(0.0,1.0) = 0.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec4 original = texture(TEXTURE,UV);
	float gray = dot(original.rgb,vec3(0.299,0.587,0.114));
	vec3 skeleton = mix(vec3(gray),vec3(0.60,0.68,0.72),0.32);
	float sweep = fract(TIME * 0.36) * 1.8 - 0.4;
	float shimmer = exp(-pow((UV.x + UV.y * 0.22 - sweep) * 10.0,2.0));
	skeleton += shimmer * 0.14;
	float filled = smoothstep(UV.x-0.014,UV.x+0.014,progress);
	if (progress <= 0.0) { filled = 0.0; }
	if (progress >= 1.0) { filled = 1.0; }
	COLOR = vec4(mix(skeleton,original.rgb,filled),original.a) * tint;
}
"""
	reveal = ShaderMaterial.new()
	reveal.shader = shader
	artwork.material = reveal
	var footer := ColorRect.new()
	footer.color = Color(0.035,0.10,0.15,0.90)
	panel.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -126
	var margin := MarginContainer.new()
	footer.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+side,18 if side in ["top","bottom"] else 36)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	margin.add_child(column)
	var heading := Label.new()
	heading.text = "PENGUIN PEAKS"
	heading.add_theme_font_size_override("font_size",26)
	column.add_child(heading)
	var row := HBoxContainer.new()
	column.add_child(row)
	stage_label = Label.new()
	stage_label.text = "Getting the snow ready…"
	stage_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_label.add_theme_font_size_override("font_size",17)
	row.add_child(stage_label)
	percent = Label.new()
	percent.text = "0%"
	percent.add_theme_font_size_override("font_size",17)
	row.add_child(percent)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	bar.max_value = 1.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#385566")
	track.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background",track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#75e0df")
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill",fill)
	column.add_child(bar)

func update_progress(value: float, stage: String) -> void:
	progress = maxf(progress,clampf(value,0.0,1.0))
	stage_label.text = stage

func _process(delta: float) -> void:
	displayed_progress = move_toward(displayed_progress,progress,delta*2.5)
	reveal.set_shader_parameter("progress",displayed_progress)
	bar.value = displayed_progress
	percent.text = "%d%%" % floori(displayed_progress*100.0)

func finish() -> void:
	update_progress(1.0,"Ready to slide!")
	# Complete the colour reveal before the short, non-blocking crossfade.
	while displayed_progress < 1.0:
		await get_tree().process_frame
	var tween := create_tween()
	tween.tween_property(panel,"modulate:a",0.0,0.30)
	await tween.finished
	queue_free()

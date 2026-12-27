class_name PenguinAnimationController extends Node

## Presentation-only controller; no movement or collision modifications.
@export var visuals_node: Node3D
@export var movement_controller: SurfMovementController
@onready var player: AnimationPlayer = visuals_node.get_node("AnimationPlayer")
var current_animation: String = ""
var preview_mode := false
var was_grounded := false
var dive_jump := false
var one_shot_remaining := 0.0
var was_sliding := false
var presentation_pitch: float = 0.0
var presentation_roll: float = 0.0
var snow: GPUParticles3D
var snow_material: ParticleProcessMaterial
var wind: AudioStreamPlayer3D
var scrape: AudioStreamPlayer3D
var trail_marks: Array[MeshInstance3D] = []
var last_mark: Vector3 = Vector3.ZERO
var mark_valid: bool = false
var trail_mesh: BoxMesh
var trail_material: StandardMaterial3D
var impact_remaining: float = 0.0
var impact_duration: float = 0.0
var impact_severity: int = 0

func _ready() -> void:
	movement_controller.jumped.connect(trigger_jump)
	# Defer the allocation itself so a scene destroyed before ready settles cannot orphan nodes.
	_create_snow.call_deferred()
	_create_feedback.call_deferred()
	movement_controller.landing_evaluated.connect(_landing_feedback)
	movement_controller.impact_detected.connect(_impact_feedback)
	_play("idle")

func _process(delta: float) -> void:
	if preview_mode:
		return
	var moving := Vector2(movement_controller.velocity.x, movement_controller.velocity.z)
	var speed := moving.length()
	var on_ground := movement_controller.grounded
	var surfing := on_ground and movement_controller.movement_state == SurfMovementController.MovementState.SURF
	var sliding := on_ground and (surfing or movement_controller.belly_sliding)

	# Keep forward facing for backwards waddling. Turn only presentation on other movement.
	var backwards := Input.is_action_pressed("move_backward") and not Input.is_action_pressed("move_forward")
	if speed > 0.25 and not backwards:
		var angle := atan2(-moving.x, -moving.y)
		visuals_node.rotation.y = lerp_angle(visuals_node.rotation.y, angle, minf(delta * 12.0, 1.0))
	_update_presentation(delta, speed, sliding, on_ground)
	_update_feedback(delta, speed, sliding)
	if one_shot_remaining > 0.0:
		one_shot_remaining = maxf(0.0, one_shot_remaining - delta)

	if on_ground and not was_grounded and one_shot_remaining <= 0.0 and not sliding:
		trigger_land()
	was_grounded = on_ground

	if impact_remaining > 0.0 and impact_severity >= 2:
		return
	if sliding:
		one_shot_remaining = 0.0
		was_sliding = true
		dive_jump = false
		if surfing and Input.is_action_pressed("move_left"):
			_play("surf_lean_left")
		elif surfing and Input.is_action_pressed("move_right"):
			_play("surf_lean_right")
		else:
			_play("belly_slide")
		return

	if one_shot_remaining > 0.0:
		return
	if not on_ground:
		_play("belly_slide" if dive_jump and movement_controller.velocity.y > -1.0 and not Input.is_action_pressed("flap") else "falling")
		return
	if was_sliding:
		was_sliding = false
		dive_jump = false
		_one_shot("recover_waddle", 0.34)
		return
	dive_jump = false
	if speed < 0.25:
		_play("idle")
	elif backwards:
		_play("waddle_backward", clampf(speed / 4.0, 0.7, 1.8))
	else:
		_play("waddle", clampf(speed / 4.0, 0.8, 1.8))

func _play(name: String, speed: float = 1.0) -> void:
	if not player.has_animation(name):
		push_error("Missing penguin animation: " + name)
		return
	player.speed_scale = speed
	if current_animation != name:
		current_animation = name
		player.play(name, 0.09)

func _one_shot(name: String, duration: float) -> void:
	one_shot_remaining = duration
	current_animation = ""
	_play(name)

func trigger_jump() -> void:
	var speed := Vector2(movement_controller.velocity.x, movement_controller.velocity.z).length()
	dive_jump = speed > 2.0 and not Input.is_action_pressed("move_backward")
	_one_shot("jump_to_belly" if dive_jump else "jump_static", 0.44 if dive_jump else 0.42)

func trigger_land(_perfect: bool = false) -> void:
	_one_shot("recover_waddle" if was_sliding or dive_jump else "land", 0.34 if was_sliding or dive_jump else 0.25)
	was_sliding = false
	dive_jump = false

func trigger_crash() -> void:
	_one_shot("crash", 0.5)

func trigger_celebration() -> void:
	_one_shot("celebration", 0.8)

func trigger_goggles_adjust() -> void:
	_one_shot("goggles_adjust", 0.6)

func preview_animation(name: String) -> void:
	preview_mode = true
	current_animation = ""
	_play(name)

func _create_snow() -> void:
	if not is_inside_tree():
		return
	snow = GPUParticles3D.new()
	snow.name = "SlideSnow"
	snow.amount = 64
	snow.lifetime = 0.45
	snow.local_coords = false
	snow.emitting = false
	snow.position = Vector3(0, -0.35, 0)
	snow_material = ParticleProcessMaterial.new()
	snow_material.direction = Vector3.UP
	snow_material.spread = 65.0
	snow_material.initial_velocity_min = 0.5
	snow_material.initial_velocity_max = 2.0
	snow_material.gravity = Vector3(0, -5, 0)
	snow_material.scale_min = 0.4
	snow_material.scale_max = 1.0
	snow.process_material = snow_material
	var mesh := SphereMesh.new()
	mesh.radius = 0.035
	mesh.height = 0.07
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.96, 1.0)
	mesh.material = material
	snow.draw_pass_1 = mesh
	movement_controller.add_child(snow)

func _update_presentation(delta: float, speed: float, sliding: bool, on_ground: bool) -> void:
	var pitch_target: float = 0.0
	var roll_target: float = 0.0
	if sliding:
		var normal: Vector3 = movement_controller.floor_normal
		var forward: Vector3 = -visuals_node.global_basis.z
		var right: Vector3 = visuals_node.global_basis.x
		pitch_target = clampf(atan2(normal.dot(forward), normal.y), -0.7, 0.7)
		roll_target = clampf(atan2(-normal.dot(right), normal.y), -0.7, 0.7)
		if movement_controller.tucked:
			pitch_target -= 0.08
	elif not on_ground and speed > 1.0:
		pitch_target = clampf(atan2(movement_controller.velocity.y, speed), -0.35, 0.35)
	var blend: float = 1.0 - exp(-10.0 * delta)
	presentation_pitch = lerpf(presentation_pitch, pitch_target, blend)
	presentation_roll = lerpf(presentation_roll, roll_target, blend)
	impact_remaining = maxf(0.0, impact_remaining - delta)
	var impact_roll: float = 0.0
	if impact_remaining > 0.0:
		var progress: float = 1.0 - impact_remaining / maxf(impact_duration, 0.001)
		if impact_severity == 3:
			impact_roll = TAU * progress
		else:
			impact_roll = sin(progress * TAU * 2.0) * (1.0 - progress) * (0.18 if impact_severity == 1 else 0.4)
	visuals_node.rotation.x = presentation_pitch
	visuals_node.rotation.z = presentation_roll + impact_roll
	if is_instance_valid(snow):
		snow.emitting = sliding and speed > 2.0 and movement_controller.surface_type != "rock"
		snow.amount_ratio = clampf(speed / 25.0, 0.1, 1.0)
		snow_material.initial_velocity_max = clampf(speed * 0.15, 1.0, 6.0)

func _noise_loop(seed_value: int, smoothing: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var data := PackedByteArray()
	var sample: float = 0.0
	for i in range(22050):
		sample = lerpf(sample, rng.randf_range(-1.0, 1.0), smoothing)
		data.append(int(clampf(sample * 90.0, -128.0, 127.0)) & 255)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 22050
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = data.size()
	return stream

func _create_feedback() -> void:
	if not is_inside_tree():
		return
	wind = AudioStreamPlayer3D.new()
	scrape = AudioStreamPlayer3D.new()
	for audio in [wind, scrape]:
		audio.volume_db = -60.0
		audio.max_distance = 20.0
		movement_controller.add_child(audio)
		audio.add_to_group(FeedbackAudioLifetime.GROUP)
	wind.stream = _noise_loop(71, 0.08)
	scrape.stream = _noise_loop(91, 0.55)
	trail_mesh = BoxMesh.new()
	trail_mesh.size = Vector3(0.25, 0.012, 0.65)
	trail_material = StandardMaterial3D.new()
	trail_material.albedo_color = Color(0.48, 0.66, 0.76, 0.38)
	trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func _update_feedback(delta: float, speed: float, sliding: bool) -> void:
	var blend: float = 1.0 - exp(-8.0 * delta)
	if is_instance_valid(wind):
		_update_loop(wind, -60.0 + clampf(speed / 40.0, 0.0, 1.0) * 42.0, blend)
	if is_instance_valid(scrape):
		var target_db: float = -60.0
		if sliding and speed > 1.0:
			target_db = -42.0 + clampf(speed / 30.0, 0.0, 1.0) * 20.0
		_update_loop(scrape, target_db, blend)
		scrape.pitch_scale = 0.7 if movement_controller.surface_type == "powder" else (1.4 if movement_controller.surface_type == "rock" else 1.0)
	if trail_mesh == null or not sliding or speed < 2.0 or movement_controller.surface_type == "rock":
		mark_valid = false
		return
	var point: Vector3 = movement_controller.global_position - movement_controller.floor_normal * 0.43
	if mark_valid and point.distance_to(last_mark) < 0.55:
		return
	last_mark = point
	mark_valid = true
	var normal: Vector3 = movement_controller.floor_normal
	var forward: Vector3 = movement_controller.velocity.slide(normal).normalized()
	if forward.is_zero_approx():
		return
	var right: Vector3 = forward.cross(normal).normalized()
	var mark := MeshInstance3D.new()
	mark.mesh = trail_mesh
	mark.material_override = trail_material
	movement_controller.get_parent().add_child(mark)
	mark.global_transform = Transform3D(Basis(right, normal, -forward), point + normal * 0.015)
	trail_marks.append(mark)
	if trail_marks.size() > 160:
		var old: MeshInstance3D = trail_marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()

## Start only audible movement loops; release their playback once faded out.
func _update_loop(audio: AudioStreamPlayer3D, target_db: float, blend: float) -> void:
	audio.volume_db = lerpf(audio.volume_db, target_db, blend)
	if target_db > -59.0 and not audio.playing and audio.is_inside_tree():
		audio.play()
		FeedbackAudioLifetime.track(audio)
	elif audio.playing and target_db <= -59.0 and audio.volume_db <= -59.0:
		audio.stop()

func _landing_feedback(quality: float) -> void:
	if quality < 0.65 and is_instance_valid(snow):
		snow.restart()
		snow.emitting = true

func _exit_tree() -> void:
	for audio in [wind, scrape]:
		if is_instance_valid(audio):
			audio.stop()
			audio.stream = null
	for mark in trail_marks:
		if is_instance_valid(mark):
			mark.queue_free()

func _impact_feedback(severity: int, _impact_speed: float) -> void:
	impact_severity = severity
	impact_duration = 0.25 if severity == 1 else (0.4 if severity == 2 else 0.55)
	impact_remaining = impact_duration
	if severity >= 2:
		_one_shot("crash", impact_duration)
	if is_instance_valid(snow):
		snow.restart()
		snow.emitting = true

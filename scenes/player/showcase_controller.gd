extends Node3D

@onready var penguin: PenguinAnimationController = $ShowcasePenguin.get_node_or_null("AnimationController")

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_accept") and not event.is_key_pressed(KEY_1) and not event.is_key_pressed(KEY_2) and not event.is_key_pressed(KEY_3) and not event.is_key_pressed(KEY_4) and not event.is_key_pressed(KEY_5) and not event.is_key_pressed(KEY_6) and not event.is_key_pressed(KEY_7) and not event.is_key_pressed(KEY_8) and not event.is_key_pressed(KEY_9) and not event.is_key_pressed(KEY_0) and not event.is_key_pressed(KEY_MINUS) and not event.is_key_pressed(KEY_PLUS) and not event.is_key_pressed(KEY_C) and not event.is_key_pressed(KEY_X) and not event.is_key_pressed(KEY_G) and not event.is_key_pressed(KEY_SPACE) and not event.is_key_pressed(KEY_R):
		return
	if not (event is InputEventKey) or not event.pressed:
		return

	match event.keycode:
		KEY_1:
			penguin.current_animation = "idle"
			print("Animation: Idle")
		KEY_2:
			penguin.current_animation = "waddle"
			print("Animation: Waddle")
		KEY_3:
			penguin.current_animation = "run"
			print("Animation: Run")
		KEY_4:
			penguin.trigger_jump()
			print("Animation: Jump")
		KEY_5:
			penguin.current_animation = "belly_slide"
			print("Animation: Belly Slide")
		KEY_6:
			penguin.current_animation = "surf_lean_left"
			print("Animation: Surf Lean Left")
		KEY_7:
			penguin.current_animation = "surf_lean_right"
			print("Animation: Surf Lean Right")
		KEY_8:
			penguin.current_animation = "airborne_flap"
			print("Animation: Airborne Flap")
		KEY_9:
			penguin.current_animation = "air_strafe_lean"
			print("Animation: Air Strafe Lean")
		KEY_0:
			penguin.current_animation = "falling"
			print("Animation: Falling")
		KEY_MINUS:
			penguin.trigger_land(false)
			print("Animation: Landing")
		KEY_PLUS:
			penguin.trigger_land(true)
			print("Animation: Perfect Landing")
		KEY_C:
			penguin.trigger_crash()
			print("Animation: Crash Tumble")
		KEY_X:
			penguin.trigger_celebration()
			print("Animation: Celebration")
		KEY_G:
			penguin.trigger_goggles_adjust()
			print("Animation: Goggles Adjust")
		KEY_SPACE:
			penguin.trigger_jump()
		KEY_R:
			penguin.current_animation = "idle"
			print("Animation reset: Idle")

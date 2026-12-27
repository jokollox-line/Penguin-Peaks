extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	change_scene_to_file("res://scenes/maps/surf_lab_v2.tscn")
	await scene_changed
	for i in range(50):
		await physics_frame
	Input.action_press("move_forward")
	for i in range(300):
		await physics_frame
	Input.action_release("move_forward")
	if FeedbackAudioLifetime.pending_count() < 2 or auto_accept_quit:
		push_error("Expected active movement playback and managed window exit")
		quit(1)
		return
	print("PASS: active movement feedback before window close")
	# Exercise the exact production notification handler; its exit status and log are the gate.
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

extends SceneTree

const LAB := "res://scenes/maps/surf_lab_v2.tscn"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(title: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ") + title)
	if not ok:
		failures += 1

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func _run() -> void:
	change_scene_to_file(LAB)
	await scene_changed
	await ticks(50)
	var lab := current_scene as SurfTransferLab
	var animation := lab.penguin.get_node("AnimationController") as PenguinAnimationController
	check("stationary penguin has no active audio playback", not animation.wind.playing and not animation.scrape.playing)
	Input.action_press("move_forward")
	await ticks(300)
	Input.action_release("move_forward")
	check("real movement starts wind and surf feedback", animation.wind.playing and animation.scrape.playing)
	lab.reset_run()
	await ticks(100)
	check("reset stops faded movement feedback", not animation.wind.playing and not animation.scrape.playing)
	var clean_resets := true
	for i in range(100):
		Input.action_press("restart")
		await ticks(2)
		Input.action_release("restart")
		await ticks(2)
		clean_resets = clean_resets and lab.resets == i + 2 and not lab.completed and lab.penguin.position.distance_to(lab.START) < 0.6 and Vector2(lab.penguin.velocity.x,lab.penguin.velocity.z).length() < 0.1
	check("100 input-driven resets clear progress and velocity", clean_resets)
	var clean_reloads := true
	for i in range(10):
		await ticks(50)
		Input.action_press("move_forward")
		await ticks(80)
		Input.action_release("move_forward")
		animation = lab.penguin.get_node("AnimationController") as PenguinAnimationController
		var old_player: WeakRef = weakref(lab.penguin)
		var old_audio: WeakRef = weakref(animation.wind)
		var nav := lab.get_node("PlaytestNavigation") as PlaytestNavigation
		clean_reloads = clean_reloads and animation.wind.playing
		nav._pause()
		nav._restart()
		await scene_changed
		await ticks(50)
		lab = current_scene as SurfTransferLab
		animation = lab.penguin.get_node("AnimationController") as PenguinAnimationController
		clean_reloads = clean_reloads and old_player.get_ref() == null and old_audio.get_ref() == null and not paused and lab.resets == 0 and not lab.completed and lab.penguin.grounded and lab.penguin.velocity.length() < 0.1 and not animation.wind.playing and not animation.scrape.playing
	check("10 pause restarts dispose old player and audio and spawn fresh", clean_reloads)
	# Exercise shutdown while the player is moving and the mixer owns a live playback.
	Input.action_press("move_forward")
	await ticks(300)
	Input.action_release("move_forward")
	check("active feedback tracked before shutdown", animation.wind.playing and animation.scrape.playing and FeedbackAudioLifetime.pending_count() >= 2)
	var shutdown_started := Time.get_ticks_msec()
	check("mixer releases all tracked playbacks before exit", await FeedbackAudioLifetime.shutdown(self))
	check("shutdown stops and clears active streams", not animation.wind.playing and not animation.scrape.playing and animation.wind.stream == null and animation.scrape.stream == null)
	print("AUDIO DRAIN elapsed_ms=", Time.get_ticks_msec() - shutdown_started, " pending=", FeedbackAudioLifetime.pending_count())
	print("RESTART LIFECYCLE failures=", failures)
	quit(failures)

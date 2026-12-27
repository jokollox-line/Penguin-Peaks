class_name FeedbackAudioLifetime extends RefCounted
## The audio mixer releases stopped playbacks asynchronously, even in headless mode.
## Track weak references, never retain a stream just to measure its lifetime.
const GROUP := &"movement_feedback_audio"
static var playbacks: Array[WeakRef] = []

static func track(player: AudioStreamPlayer3D) -> void:
	_prune()
	if player.has_stream_playback():
		playbacks.append(weakref(player.get_stream_playback()))

static func _prune() -> void:
	for i in range(playbacks.size() - 1, -1, -1):
		if playbacks[i].get_ref() == null:
			playbacks.remove_at(i)

static func pending_count() -> int:
	_prune()
	return playbacks.size()

## Used only when exiting the game or finishing a test, not on normal scene transitions.
## Pause simulation before stopping so a moving penguin cannot restart a loop.
static func shutdown(tree: SceneTree, timeout_ms: int = 1500) -> bool:
	tree.paused = true
	for node in tree.get_nodes_in_group(GROUP):
		var player := node as AudioStreamPlayer3D
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	var deadline := Time.get_ticks_msec() + timeout_ms
	while pending_count() > 0 and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	return pending_count() == 0

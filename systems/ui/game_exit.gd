extends Node
## Let the mixer retire feedback before destroying the engine on a window-close request.
var closing := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not closing:
		closing = true
		_finish_exit.call_deferred()

func _finish_exit() -> void:
	var drained := await FeedbackAudioLifetime.shutdown(get_tree())
	if not drained:
		push_warning("Movement feedback audio did not retire before shutdown")
	else:
		print("MOVEMENT AUDIO SHUTDOWN drained")
	get_tree().quit(0 if drained else 1)

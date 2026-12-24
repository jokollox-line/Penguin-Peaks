extends CoursePlay
## Mountain Pass uses the shared course HUD and controls.
func _ready() -> void:
	super._ready()
	$StartGate/Sign.text = "START"
	$FinishGate/Sign.text = "FINISH"

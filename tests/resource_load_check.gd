extends SceneTree
var fails: int = 0
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	_scan("res://")
	print("LOAD CHECK failures=", fails)
	quit(fails)
func _scan(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null: return
	for name in dir.get_directories():
		if not name.begins_with("."):
			_scan(path.path_join(name))
	for name in dir.get_files():
		if name.get_extension() in ["tscn", "tres", "gd"]:
			var file := path.path_join(name)
			var resource := load(file)
			if resource == null:
				print("FAILED LOAD ", file)
				fails += 1
			elif resource is PackedScene:
				var instance := (resource as PackedScene).instantiate()
				if instance == null:
					fails += 1
				else:
					instance.free()

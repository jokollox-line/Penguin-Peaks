class_name PeakRouteGraph extends Resource
## Logical graph: physical segments are stored once; races reference ordered IDs.
## Geometry publishing remains the responsibility of the mountain editor.
@export var nodes: Dictionary = {}
@export var segments: Dictionary = {}
@export var races: Dictionary = {}

func add_node(id: String, position: Vector3) -> bool:
	if id.is_empty() or nodes.has(id) or not position.is_finite():
		return false
	nodes[id] = position
	return true

func add_segment(id: String, from_id: String, to_id: String, geometry_id: String, revision: String = "1") -> bool:
	if id.is_empty() or segments.has(id) or geometry_id.is_empty() or revision.is_empty() or from_id == to_id:
		return false
	if not nodes.has(from_id) or not nodes.has(to_id):
		return false
	for segment in segments.values():
		if segment.geometry == geometry_id:
			return false
	segments[id] = {"from": from_id, "to": to_id, "geometry": geometry_id, "revision":revision}
	return true

func register_race(id: String, path: Array[String]) -> bool:
	if id.is_empty() or races.has(id) or path.is_empty():
		return false
	var previous := ""
	var visited := {}
	for segment_id in path:
		if not segments.has(segment_id) or visited.has(segment_id):
			return false
		var segment: Dictionary = segments[segment_id]
		if not previous.is_empty() and previous != segment.from:
			return false
		previous = segment.to
		visited[segment_id] = true
	races[id] = path.duplicate()
	return true

func users_of(segment_id: String) -> Array[String]:
	var result: Array[String] = []
	for race_id in races:
		if segment_id in races[race_id]:
			result.append(race_id)
	result.sort()
	return result

func remove_segment(id: String) -> bool:
	if not segments.has(id) or not users_of(id).is_empty():
		return false
	return segments.erase(id)

## Each race owns its own progress index, even on a shared physical segment.
func advance(race_id: String, next_index: int, crossed_segment: String) -> int:
	if not races.has(race_id):
		return -1
	var path: Array = races[race_id]
	if next_index < 0 or next_index >= path.size():
		return -1
	return next_index + 1 if path[next_index] == crossed_segment else -1

## Explicit revision change of a physical segment. Dependent path hashes
## change automatically while unrelated paths retain their existing key.
func revise_segment(id: String, revision: String) -> bool:
	if not segments.has(id) or revision.is_empty():
		return false
	segments[id]["revision"]=revision
	return true

func race_revision(id: String) -> String:
	if not races.has(id): return ""
	var ordered: Array=[]
	for segment_id in races[id]:
		var segment: Dictionary=segments[segment_id]
		ordered.append([segment_id,segment.geometry,segment.get("revision","1"),nodes[segment.from],nodes[segment.to]])
	return JSON.stringify(ordered).sha256_text()

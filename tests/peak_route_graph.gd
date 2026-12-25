extends SceneTree

func _initialize() -> void:
	var graph := PeakRouteGraph.new()
	var ok := true
	for id in ["start","fork","left","right","merge","finish"]:
		ok = graph.add_node(id, Vector3.ZERO) and ok
	for edge in [["shared","start","fork"],["a","fork","left"],["b","fork","right"],["c","left","merge"],["d","right","merge"],["end","merge","finish"]]:
		ok = graph.add_segment(edge[0],edge[1],edge[2],edge[0]) and ok
	var a: Array[String] = ["shared","a","c","end"]
	var b: Array[String] = ["shared","b","d","end"]
	var invalid: Array[String] = ["a","d"]
	ok = graph.register_race("A",a) and ok
	ok = graph.register_race("B",b) and ok
	ok = not graph.register_race("invalid",invalid) and ok
	ok = graph.users_of("shared").size()==2 and graph.users_of("end").size()==2 and ok
	ok = not graph.remove_segment("shared") and ok
	ok = not graph.add_segment("duplicate","start","fork","shared") and ok
	ok = graph.advance("A",0,"shared")==1 and graph.advance("B",0,"shared")==1 and ok
	ok = graph.advance("A",1,"b")==-1 and graph.advance("B",1,"b")==2 and ok
	print("PEAK ROUTE GRAPH failures=",0 if ok else 1)
	quit(0 if ok else 1)

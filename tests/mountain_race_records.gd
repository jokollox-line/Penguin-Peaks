extends SceneTree
var failures:=0
func _initialize()->void:
	call_deferred("_run")
func check(label:String,ok:bool)->void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1

func _run()->void:
	var data:=PeakWorldDefinition.generate(2412).with_showcase().with_frozen_waves().with_terrain_showcases()
	var lane:=data.routes.size()-1
	var id:=data.routes[lane].course_id
	check("fixture has actual fork",data.routes[lane].is_junction())
	var graph:=PeakJunctionProfile.graph(data,lane)
	var left:=graph.race_revision("left")
	var right:=graph.race_revision("right")
	var left_key:=PeakRaceRecords.key(id,"left",left)
	var right_key:=PeakRaceRecords.key(id,"right",right)
	check("two branch keys independent",left_key!=right_key and left!=right)
	var copy:=data.copy_world()
	copy.routes[0].modules[0].extra_drop+=0.1
	var same:=PeakJunctionProfile.graph(copy,lane)
	check("unrelated route edit does not invalidate fork records",same.race_revision("left")==left and same.race_revision("right")==right)
	check("edited route revision changes",copy.route_geometry_revision(0)!=data.route_geometry_revision(0))
	var other:=data.copy_world()
	other.routes[lane].anchor.y+=2
	var moved:=PeakJunctionProfile.graph(other,lane)
	check("physical fork relocation invalidates both dependent paths",moved.race_revision("left")!=left and moved.race_revision("right")!=right)
	check("shared segment change invalidates both",graph.revise_segment("shared","edit-2") and graph.race_revision("left")!=left and graph.race_revision("right")!=right)
	var shared_left:=graph.race_revision("left")
	var shared_right:=graph.race_revision("right")
	check("left-only segment change preserves right",graph.revise_segment("left","edit-3") and graph.race_revision("left")!=shared_left and graph.race_revision("right")==shared_right)
	var directory:="user://qa_race_records_"+str(Time.get_ticks_usec())
	var fast:Dictionary={"time":1.0,"peak":10.0,"splits":[0.25,0.5,0.75],"samples":PackedVector3Array()}
	for i in range(11): fast.samples.append(Vector3(0,0,i))
	check("valid record writes atomically",PeakRaceRecords.save_if_better(directory,left_key,fast))
	check("exact record loads",PeakRaceRecords.load_record(directory,left_key)==fast)
	check("different branch has no fabricated record",PeakRaceRecords.load_record(directory,right_key).is_empty())
	var slow:=fast.duplicate(true)
	slow.time=1.1
	slow.samples.append(Vector3(0,0,11))
	check("slower time cannot overwrite PB",not PeakRaceRecords.save_if_better(directory,left_key,slow) and PeakRaceRecords.load_record(directory,left_key)==fast)
	var faster:=fast.duplicate(true)
	faster.time=0.9
	faster.samples.resize(10)
	check("faster legitimate record replaces PB",PeakRaceRecords.save_if_better(directory,left_key,faster) and PeakRaceRecords.load_record(directory,left_key)==faster)
	var invalid:=fast.duplicate(true)
	invalid.splits=[0.25,0.25,0.75]
	check("invalid split order rejected",not PeakRaceRecords.save_if_better(directory,right_key,invalid))
	invalid=fast.duplicate(true)
	invalid.samples[1]=Vector3.INF
	check("nonfinite telemetry rejected",not PeakRaceRecords.save_if_better(directory,right_key,invalid))
	var new_key:=PeakRaceRecords.key(id,"left",graph.race_revision("left"))
	check("old revision retained, new revision unranked",new_key!=left_key and PeakRaceRecords.load_record(directory,new_key).is_empty() and not PeakRaceRecords.load_record(directory,left_key).is_empty())
	DirAccess.remove_absolute(PeakRaceRecords.filename(directory,left_key))
	DirAccess.remove_absolute(directory)
	print("MOUNTAIN RACE RECORDS failures=",failures)
	quit(failures)

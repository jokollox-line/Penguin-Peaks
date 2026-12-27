class_name PeakRaceRecords extends RefCounted
## Local records only. Race identity, geometry revision and physics revision
## are separate; old revisions are retained rather than overwritten.
const SCHEMA := 1
const INTERVAL := 0.1
const MAX_SAMPLES := 36000
const SPLIT_FRACTIONS := [0.25,0.5,0.75]
const DEFAULT_DIRECTORY := "user://mountain_race_records"

static func key(course_id: String,path_id: String,revision: String) -> String:
	return JSON.stringify([SCHEMA,course_id,path_id,revision,CourseRunner.PHYSICS_VERSION,Engine.physics_ticks_per_second]).sha256_text()

static func filename(directory: String,record_key: String) -> String:
	return directory.path_join(record_key+".cfg")

static func valid(record: Dictionary) -> bool:
	var duration: Variant=record.get("time")
	var peak: Variant=record.get("peak")
	var splits: Variant=record.get("splits")
	var samples: Variant=record.get("samples")
	if not (duration is float or duration is int) or not is_finite(float(duration)) or float(duration)<=0.0:
		return false
	if not (peak is float or peak is int) or not is_finite(float(peak)) or float(peak)<0.0:
		return false
	if not splits is Array or splits.size()!=SPLIT_FRACTIONS.size():
		return false
	var previous:=0.0
	for split in splits:
		if not (split is float or split is int) or not is_finite(float(split)) or float(split)<=previous or float(split)>=float(duration):
			return false
		previous=float(split)
	if not samples is PackedVector3Array or samples.size()<2 or samples.size()>=MAX_SAMPLES or absf(float(samples.size()-1)*INTERVAL-float(duration))>INTERVAL+0.001:
		return false
	for point in samples:
		if not point.is_finite(): return false
	return true

static func load_record(directory: String,record_key: String) -> Dictionary:
	if record_key.is_empty(): return {}
	var config:=ConfigFile.new()
	if config.load(filename(directory,record_key))!=OK or config.get_value("race","key","")!=record_key:
		return {}
	var record: Dictionary={"time":config.get_value("race","time",0.0),"peak":config.get_value("race","peak",0.0),"splits":config.get_value("race","splits",[]),"samples":config.get_value("race","samples",PackedVector3Array())}
	return record if valid(record) else {}

static func save_if_better(directory: String,record_key: String,record: Dictionary) -> bool:
	if record_key.is_empty() or not valid(record): return false
	var prior:=load_record(directory,record_key)
	if not prior.is_empty() and float(prior.time)<=float(record.time): return false
	if DirAccess.make_dir_recursive_absolute(directory)!=OK: return false
	var config:=ConfigFile.new()
	config.set_value("race","key",record_key)
	for field in ["time","peak","splits","samples"]:
		config.set_value("race",field,record[field])
	var path:=filename(directory,record_key)
	var temp:=path+".tmp"
	if config.save(temp)!=OK: return false
	var error:=DirAccess.rename_absolute(temp,path)
	if error!=OK: DirAccess.remove_absolute(temp)
	return error==OK

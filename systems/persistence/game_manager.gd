class_name GameManager extends Node

var current_state: int = 0
var fish: int = 0
var local_best_times: Dictionary = {}
var course_completions: Dictionary = {}
var mountain_unlocks: Dictionary = {}
var achievements: Dictionary = {}
var cosmetic_inventory: Dictionary = {}
var equipped_loadout: Dictionary = {}
var crates_owned: Dictionary = {}
var processed_events: Array = []

const SAVE_VERSION: int = 2
const SAVE_PATH: String = "user://penguin_peaks_save.json"
var save_path: String = SAVE_PATH

signal state_changed(new_state: int)
signal fish_changed(new_amount: int)
signal best_time_updated(course: String, difficulty: String, time: float)
signal medal_earned(course: String, difficulty: String, medal: String)
signal mountain_unlocked(mountain_id: String)
signal achievement_unlocked(achievement_id: String)
signal cosmetic_acquired(cosmetic_id: String)
signal crate_acquired(crate_type: String)
signal crate_opened(crate_type: String, reward_id: String, rarity: String)
signal inventory_changed()
signal save_corrupted(reason: String)

func _ready() -> void:
	_load_save()

func _load_save() -> void:
	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	var json_result: Variant = parser.data if parse_error == OK else null
	file.close()
	if json_result == null or typeof(json_result) != TYPE_DICTIONARY:
		save_corrupted.emit("save file is not a dictionary")
		return
	var data: Dictionary = json_result
	if not data.has("version") or data.version != SAVE_VERSION:
		_attempt_migration(data)
		return
	_restore_from_dict(data)

func _attempt_migration(data: Dictionary) -> void:
	var old_version: int = 0
	if data.has("version"):
		old_version = int(data["version"])
	if old_version == 1:
		if data.has("fish"):
			fish = int(data["fish"])
		if data.has("best_times") and typeof(data["best_times"]) == TYPE_DICTIONARY:
			local_best_times = data["best_times"]
		_save()
		return
	save_corrupted.emit("unsupported save version: %d" % [old_version])

func _restore_from_dict(data: Dictionary) -> void:
	if data.has("fish"):
		fish = int(data["fish"])
	if data.has("best_times") and typeof(data["best_times"]) == TYPE_DICTIONARY:
		local_best_times = data["best_times"]
	if data.has("course_completions") and typeof(data["course_completions"]) == TYPE_DICTIONARY:
		course_completions = data["course_completions"]
	if data.has("mountain_unlocks") and typeof(data["mountain_unlocks"]) == TYPE_DICTIONARY:
		mountain_unlocks = data["mountain_unlocks"]
	if data.has("achievements") and typeof(data["achievements"]) == TYPE_DICTIONARY:
		achievements = data["achievements"]
	if data.has("cosmetic_inventory") and typeof(data["cosmetic_inventory"]) == TYPE_DICTIONARY:
		cosmetic_inventory = data["cosmetic_inventory"]
	if data.has("equipped_loadout") and typeof(data["equipped_loadout"]) == TYPE_DICTIONARY:
		equipped_loadout = data["equipped_loadout"]
	if data.has("crates_owned") and typeof(data["crates_owned"]) == TYPE_DICTIONARY:
		crates_owned = data["crates_owned"]
	if data.has("processed_events") and typeof(data["processed_events"]) == TYPE_ARRAY:
		processed_events = data["processed_events"]

func save_game() -> void:
	_save()

func _save() -> void:
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"fish": fish,
		"best_times": local_best_times,
		"course_completions": course_completions,
		"mountain_unlocks": mountain_unlocks,
		"achievements": achievements,
		"cosmetic_inventory": cosmetic_inventory,
		"equipped_loadout": equipped_loadout,
		"crates_owned": crates_owned,
		"processed_events": processed_events
	}
	var json_string: String = JSON.stringify(data)
	var temp_file: FileAccess = FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if temp_file == null:
		push_error("GameManager: could not open temp save file")
		return
	temp_file.store_string(json_string)
	temp_file.close()
	var dir: DirAccess = DirAccess.open("user://")
	if dir == null:
		push_error("GameManager: could not access user:// directory")
		return
	if dir.file_exists(save_path):
		dir.remove(save_path)
	dir.rename(save_path + ".tmp", save_path)

func award_fish(amount: int, source: String = "") -> void:
	if amount < 0:
		amount = 0
	fish += amount
	fish_changed.emit(fish)
	_save()

func spend_fish(amount: int) -> bool:
	if amount < 0:
		return false
	if fish < amount:
		return false
	fish -= amount
	fish_changed.emit(fish)
	_save()
	return true

func get_fish() -> int:
	return fish

func record_best_time(course: String, difficulty: String, time: float) -> bool:
	var key: String = course + "|" + difficulty
	var previous: float = INF
	if local_best_times.has(key):
		previous = local_best_times[key]
	if time >= previous:
		return false
	local_best_times[key] = time
	best_time_updated.emit(course, difficulty, time)
	if not course_completions.has(course):
		course_completions[course] = {
			"best_time": time,
			"medals": {},
			"completed": true
		}
	else:
		var record: Dictionary = course_completions[course]
		record["best_time"] = time
		record["completed"] = true
	var medal: String = _medal_for_time(course, difficulty, time)
	if medal != "None":
		if not course_completions[course].has("medals"):
			course_completions[course]["medals"] = {}
		course_completions[course]["medals"][difficulty] = medal
		medal_earned.emit(course, difficulty, medal)
	_save()
	_unlock_mountain_for_course(course)
	return true

func _unlock_mountain_for_course(course_id: String) -> void:
	match course_id:
		"course_01":
			unlock_mountain("flipper_forest")
		"course_05":
			unlock_mountain("glacier_valley")

func _medal_for_time(course: String, difficulty: String, time: float) -> String:
	var par: Variant = _get_course_par_times(course, difficulty)
	if par == null:
		return "None"
	if time <= par.get("platinum", INF):
		return "Platinum"
	if time <= par.get("gold", INF):
		return "Gold"
	if time <= par.get("silver", INF):
		return "Silver"
	if time <= par.get("bronze", INF):
		return "Bronze"
	return "None"

func _get_course_par_times(course: String, difficulty: String) -> Variant:
	for path in ResourceLoader.list_directory("res://resources/courses"):
		if not path.ends_with(".tres"):
			continue
		var definition := load("res://resources/courses/" + path) as CourseDefinition
		if definition == null or definition.course_id != course or definition.difficulty != difficulty:
			continue
		return {
			"bronze": definition.par_bronze,
			"silver": definition.par_silver,
			"gold": definition.par_gold,
			"platinum": definition.par_platinum
		}
	return null

func get_best_time(course: String, difficulty: String) -> float:
	var key: String = course + "|" + difficulty
	var best: float = INF
	if local_best_times.has(key):
		best = local_best_times[key]
	return best

func get_medal(course: String, difficulty: String) -> String:
	if not course_completions.has(course):
		return "None"
	var record: Dictionary = course_completions[course]
	if not record.has("medals") or typeof(record["medals"]) != TYPE_DICTIONARY:
		return "None"
	var medal: String = "None"
	if record["medals"].has(difficulty):
		medal = record["medals"][difficulty]
	return medal

func is_course_completed(course: String) -> bool:
	if not course_completions.has(course):
		return false
	var completed: bool = false
	if course_completions[course].has("completed"):
		completed = course_completions[course]["completed"]
	return completed

func is_mountain_unlocked(mountain_id: String) -> bool:
	var unlocked: bool = false
	if mountain_unlocks.has(mountain_id):
		unlocked = mountain_unlocks[mountain_id]
	return unlocked

func unlock_mountain(mountain_id: String) -> bool:
	if mountain_unlocks.has(mountain_id) and mountain_unlocks[mountain_id]:
		return false
	mountain_unlocks[mountain_id] = true
	mountain_unlocked.emit(mountain_id)
	_save()
	return true

func is_achievement_unlocked(achievement_id: String) -> bool:
	if not achievements.has(achievement_id):
		return false
	var unlocked: bool = false
	if achievements[achievement_id].has("unlocked"):
		unlocked = achievements[achievement_id]["unlocked"]
	return unlocked

func unlock_achievement(achievement_id: String) -> bool:
	if is_achievement_unlocked(achievement_id):
		return false
	achievements[achievement_id] = {
		"unlocked": true,
		"unlocked_at": Time.get_ticks_msec() / 1000.0
	}
	achievement_unlocked.emit(achievement_id)
	_save()
	return true

func has_cosmetic(cosmetic_id: String) -> bool:
	if not cosmetic_inventory.has(cosmetic_id):
		return false
	var entry: Dictionary = cosmetic_inventory[cosmetic_id]
	if entry.has("owned"):
		return entry["owned"]
	return false

func get_cosmetic_quantity(cosmetic_id: String) -> int:
	if not cosmetic_inventory.has(cosmetic_id):
		return 0
	var entry: Dictionary = cosmetic_inventory[cosmetic_id]
	var qty: int = 0
	if entry.has("quantity"):
		qty = int(entry["quantity"])
	return qty

func acquire_cosmetic(cosmetic_id: String, quantity: int = 1) -> bool:
	if quantity < 1:
		return false
	if not cosmetic_inventory.has(cosmetic_id):
		cosmetic_inventory[cosmetic_id] = {
			"owned": true,
			"quantity": quantity
		}
	else:
		cosmetic_inventory[cosmetic_id]["owned"] = true
		cosmetic_inventory[cosmetic_id]["quantity"] = int(cosmetic_inventory[cosmetic_id]["quantity"]) + quantity
	cosmetic_acquired.emit(cosmetic_id)
	inventory_changed.emit()
	_save()
	return true

func remove_cosmetic(cosmetic_id: String, quantity: int = 1) -> bool:
	if not has_cosmetic(cosmetic_id):
		return false
	var current: int = get_cosmetic_quantity(cosmetic_id)
	if current <= quantity:
		cosmetic_inventory.erase(cosmetic_id)
		for slot in equipped_loadout.keys():
			if equipped_loadout[slot] == cosmetic_id:
				equipped_loadout.erase(slot)
	else:
		cosmetic_inventory[cosmetic_id]["quantity"] = current - quantity
	inventory_changed.emit()
	_save()
	return true

func get_equipped(slot: String) -> String:
	var equipped: String = ""
	if equipped_loadout.has(slot):
		equipped = equipped_loadout[slot]
	return equipped

func equip_cosmetic(slot: String, cosmetic_id: String) -> bool:
	if cosmetic_id != "" and not has_cosmetic(cosmetic_id):
		return false
	equipped_loadout[slot] = cosmetic_id
	inventory_changed.emit()
	_save()
	return true

func unequip_cosmetic(slot: String) -> bool:
	if not equipped_loadout.has(slot):
		return false
	equipped_loadout.erase(slot)
	inventory_changed.emit()
	_save()
	return true

func get_crate_quantity(crate_type: String) -> int:
	var qty: int = 0
	if crates_owned.has(crate_type):
		qty = int(crates_owned[crate_type])
	return qty

func acquire_crate(crate_type: String, quantity: int = 1) -> bool:
	if quantity < 1:
		return false
	var current: int = get_crate_quantity(crate_type)
	crates_owned[crate_type] = current + quantity
	crate_acquired.emit(crate_type)
	_save()
	return true

func consume_crate(crate_type: String, quantity: int = 1) -> bool:
	if get_crate_quantity(crate_type) < quantity:
		return false
	crates_owned[crate_type] = int(crates_owned[crate_type]) - quantity
	if crates_owned[crate_type] <= 0:
		crates_owned.erase(crate_type)
	_save()
	return true

func is_event_processed(event_id: String) -> bool:
	return processed_events.has(event_id)

func mark_event_processed(event_id: String) -> void:
	if not processed_events.has(event_id):
		processed_events.append(event_id)
		_save()

func validate_integrity() -> Array:
	var issues: Array = []
	for slot in equipped_loadout.keys():
		var cid: String = equipped_loadout[slot]
		if cid != "" and not has_cosmetic(cid):
			issues.append("equipped cosmetic %s missing from inventory (slot %s)" % [cid, slot])
			unequip_cosmetic(slot)
	for cid in cosmetic_inventory.keys():
		var entry: Dictionary = cosmetic_inventory[cid]
		if not entry.has("quantity") or int(entry["quantity"]) < 1:
			issues.append("cosmetic %s has invalid quantity" % [cid])
			cosmetic_inventory[cid]["quantity"] = 1
	if fish < 0:
		issues.append("fish is negative: %d" % [fish])
		fish = 0

	# Ensure all known mountains have unlock entries (old saves may be missing new mountains)
	var known_mountains: Array = ["rookie_ridge", "flipper_forest", "glacier_valley", "absolute_zero", "avalanche_alley", "cloudbreaker"]
	for mtn in known_mountains:
		if not mountain_unlocks.has(mtn):
			mountain_unlocks[mtn] = false
			issues.append("mountain %s missing from unlocks, defaulting to locked" % [mtn])

	if issues.size() > 0:
		_save()
	return issues
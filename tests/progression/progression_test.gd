class_name ProgressionTest extends Node

var failures: int = 0
const TEST_SAVE: String = "user://penguin_peaks_test_save.json"
var gm: GameManager
var opener: CrateOpener
var snow_crate: CrateDefinition

func _ready() -> void:
	DirAccess.remove_absolute(TEST_SAVE)
	gm = GameManager.new()
	gm.save_path = TEST_SAVE
	add_child(gm)

	opener = CrateOpener.new()
	add_child(opener)
	opener.game_manager = gm

	snow_crate = load("res://resources/crates/snow_crate.tres")

	# --- Fish tests ---
	_test_fish_award()
	_test_fish_spend()
	_test_fish_negative_rejected()

	# --- Course / time / medal tests ---
	_test_record_best_time()
	_test_record_best_time_no_improvement()
	_test_medal_award()
	_test_course_completion()

	# --- Mountain unlock tests ---
	_test_mountain_unlock()

	# --- Achievement tests ---
	_test_achievement_unlock()
	_test_achievement_no_duplicate()

	# --- Cosmetic inventory tests ---
	_test_acquire_cosmetic()
	_test_cosmetic_duplicate_quantity()
	_test_equip_unequip()
	_test_equip_missing_rejected()
	_test_integrity_fixes_equipped_missing()

	# --- Crate tests ---
	_test_crate_acquire_consume()
	_test_crate_open_not_enough()
	_test_crate_opener_duplicate_protection()

	# --- Save integrity tests ---
	_test_save_load_roundtrip()
	_test_corrupted_save_handling()
	_test_processed_events_duplicate_protection()

	# --- Report ---
	if failures == 0:
		print("PROGRESSION TESTS: ALL TESTS PASSED")
	else:
		print("PROGRESSION TESTS: %d FAILURES" % [failures])
	DirAccess.remove_absolute(TEST_SAVE)
	get_tree().quit(failures)

func _check(name: String, condition: bool) -> void:
	if condition:
		print("PASS: %s" % [name])
	else:
		failures += 1
		print("FAIL: %s" % [name])

func _approx(a: float, b: float, tolerance: float = 0.01) -> bool:
	return abs(a - b) <= tolerance

# --- Fish ---

func _test_fish_award() -> void:
	gm.fish = 0
	gm.award_fish(100, "test")
	_check("fish awarded", gm.get_fish() == 100)

func _test_fish_spend() -> void:
	gm.fish = 100
	_check("fish spent", gm.spend_fish(30))
	_check("fish remaining", gm.get_fish() == 70)

func _test_fish_negative_rejected() -> void:
	gm.fish = 100
	_check("negative spend rejected", not gm.spend_fish(-10))
	_check("fish unchanged", gm.get_fish() == 100)
	gm.award_fish(-50, "test")
	_check("fish still 100 after negative award", gm.get_fish() == 100)

# --- Course / time / medals ---

func _test_record_best_time() -> void:
	var result: bool = gm.record_best_time("course_01", "Easy", 30.0)
	_check("best time recorded", result)
	_check("best time stored", _approx(gm.get_best_time("course_01", "Easy"), 30.0))
	_check("course completed", gm.is_course_completed("course_01"))

func _test_record_best_time_no_improvement() -> void:
	gm.record_best_time("course_01", "Easy", 30.0)
	var result: bool = gm.record_best_time("course_01", "Easy", 45.0)
	_check("slower time not recorded", not result)
	_check("best time unchanged", _approx(gm.get_best_time("course_01", "Easy"), 30.0))

func _test_medal_award() -> void:
	gm.record_best_time("course_01", "Easy", 20.0)
	var medal: String = gm.get_medal("course_01", "Easy")
	_check("medal awarded for fast time", medal != "None")

func _test_course_completion() -> void:
	gm.record_best_time("course_02", "Hard", 60.0)
	_check("course_02 marked completed", gm.is_course_completed("course_02"))
	_check("course_03 not completed", not gm.is_course_completed("course_03"))

# --- Mountain unlocks ---

func _test_mountain_unlock() -> void:
	_check("Rookie Ridge not unlocked by default", not gm.is_mountain_unlocked("rookie_ridge"))
	gm.unlock_mountain("rookie_ridge")
	_check("Rookie Ridge unlocked", gm.is_mountain_unlocked("rookie_ridge"))
	_check("unlocking again returns false", not gm.unlock_mountain("rookie_ridge"))

# --- Achievements ---

func _test_achievement_unlock() -> void:
	_check("achievement not unlocked by default", not gm.is_achievement_unlocked("first_run"))
	gm.unlock_achievement("first_run")
	_check("achievement unlocked", gm.is_achievement_unlocked("first_run"))

func _test_achievement_no_duplicate() -> void:
	gm.unlock_achievement("first_run")
	_check("re-unlock returns false", not gm.unlock_achievement("first_run"))

# --- Cosmetics ---

func _test_acquire_cosmetic() -> void:
	_check("does not own ice_skin initially", not gm.has_cosmetic("ice_skin"))
	gm.acquire_cosmetic("ice_skin", 1)
	_check("owns ice_skin after acquire", gm.has_cosmetic("ice_skin"))
	_check("ice_skin quantity is 1", gm.get_cosmetic_quantity("ice_skin") == 1)

func _test_cosmetic_duplicate_quantity() -> void:
	gm.acquire_cosmetic("ice_skin", 2)
	_check("ice_skin quantity is 3", gm.get_cosmetic_quantity("ice_skin") == 3)

func _test_equip_unequip() -> void:
	_check("equip ice_skin as skin", gm.equip_cosmetic("skin", "ice_skin"))
	_check("equipped skin is ice_skin", gm.get_equipped("skin") == "ice_skin")
	_check("unequip skin", gm.unequip_cosmetic("skin"))
	_check("skin slot empty", gm.get_equipped("skin") == "")

func _test_equip_missing_rejected() -> void:
	_check("equip non-owned cosmetic rejected", not gm.equip_cosmetic("skin", "crown_hat"))

func _test_integrity_fixes_equipped_missing() -> void:
	gm.equipped_loadout["hat"] = "nonexistent_hat"
	var issues: Array = gm.validate_integrity()
	_check("integrity found missing equipped item", issues.size() > 0)
	_check("nonexistent_hat unequipped", gm.get_equipped("hat") == "")

# --- Crates ---

func _test_crate_acquire_consume() -> void:
	_check("no snow crates initially", gm.get_crate_quantity("snow_crate") == 0)
	gm.acquire_crate("snow_crate", 3)
	_check("has 3 snow crates", gm.get_crate_quantity("snow_crate") == 3)
	_check("consume 1 snow crate", gm.consume_crate("snow_crate", 1))
	_check("has 2 snow crates", gm.get_crate_quantity("snow_crate") == 2)

func _test_crate_open_not_enough() -> void:
	var result: Dictionary = opener.open_crate("glacier_crate", snow_crate)
	_check("opening without crates returns empty", result.size() == 0)

func _test_crate_opener_duplicate_protection() -> void:
	gm.crates_owned = {"snow_crate": 1}
	gm.cosmetic_inventory = {
		"wool_hat": {"owned": true, "quantity": 1},
		"sunglasses": {"owned": true, "quantity": 1},
		"neck_scarf": {"owned": true, "quantity": 1}
	}
	for rarity in ["Common", "Uncommon", "Rare", "Epic", "Legendary"]:
		for item in snow_crate.get_cosmetics_for_rarity(rarity):
			gm.cosmetic_inventory[item] = {"owned": true, "quantity": 1}
	var fish_before := gm.get_fish()
	var result: Dictionary = opener.open_crate("snow_crate", snow_crate)
	_check("crate opened result has keys", result.has("duplicate"))
	if result.has("duplicate"):
		_check("duplicate detected", result["duplicate"] == true)
		_check("fallback fish awarded", result.get("fallback_fish", 0) > 0)
	var fish_increased: bool = gm.get_fish() > fish_before
	_check("fish increased from duplicate fallback", fish_increased)

# --- Save / load ---

func _test_save_load_roundtrip() -> void:
	gm.fish = 500
	gm.acquire_cosmetic("ice_skin", 1)
	gm.equip_cosmetic("skin", "ice_skin")
	gm.unlock_mountain("flipper_forest")
	gm.unlock_achievement("test_achievement")
	gm.record_best_time("course_01", "Easy", 25.0)
	var expected_best := gm.get_best_time("course_01", "Easy")
	gm.acquire_crate("glacier_crate", 2)
	gm.mark_event_processed("test_event_123")

	gm.save_game()

	var gm2: GameManager = GameManager.new()
	gm2.save_path = TEST_SAVE
	add_child(gm2)
	gm2._load_save()

	_check("fish loaded", gm2.get_fish() == 500)
	_check("cosmetic loaded", gm2.has_cosmetic("ice_skin"))
	_check("equipped loaded", gm2.get_equipped("skin") == "ice_skin")
	_check("mountain loaded", gm2.is_mountain_unlocked("flipper_forest"))
	_check("achievement loaded", gm2.is_achievement_unlocked("test_achievement"))
	_check("best time loaded", _approx(gm2.get_best_time("course_01", "Easy"), expected_best))
	_check("crate loaded", gm2.get_crate_quantity("glacier_crate") == 2)
	_check("event processed loaded", gm2.is_event_processed("test_event_123"))

# --- Corrupted save ---

func _test_corrupted_save_handling() -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	if file != null:
		file.store_string("this is not valid json {{{")
		file.close()

	var gm3: GameManager = GameManager.new()
	gm3.save_path = TEST_SAVE
	add_child(gm3)
	_check("corrupted save uses defaults", gm3.get_fish() == 0)

	gm.save_game()

# --- Processed events ---

func _test_processed_events_duplicate_protection() -> void:
	_check("event not processed initially", not gm.is_event_processed("new_event"))
	gm.mark_event_processed("new_event")
	_check("event marked processed", gm.is_event_processed("new_event"))
	gm.mark_event_processed("new_event")
	_check("duplicate mark doesn't duplicate entry", gm.processed_events.count("new_event") == 1)

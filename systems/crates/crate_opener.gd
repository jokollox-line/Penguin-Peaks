class_name CrateOpener extends Node

@onready var game_manager: GameManager = _find_game_manager()

signal crate_opened(crate_type: String, reward_id: String, rarity: String)
signal cosmetic_acquired(cosmetic_id: String)
signal fish_awarded(amount: int)
signal no_duplicates_available(crate_type: String)

func _find_game_manager() -> GameManager:
	var root: Node = get_tree().get_root()
	var gm: Node = root.get_node_or_null("GameManager")
	if gm != null and gm is GameManager:
		return gm as GameManager
	# Fallback: search loaded scenes
	var gm2: Node = get_node_or_null("/root/GameManager")
	if gm2 != null and gm2 is GameManager:
		return gm2 as GameManager
	return null

func open_crate(crate_type: String, crate_def: CrateDefinition) -> Dictionary:
	if game_manager == null:
		push_error("CrateOpener: no GameManager available")
		return {}
	if crate_def == null:
		push_error("CrateOpener: no CrateDefinition provided")
		return {}
	if not crate_def.is_valid_distribution():
		push_error("CrateOpener: crate %s has invalid rarity distribution" % [crate_def.crate_id])
		return {}
	if game_manager.get_crate_quantity(crate_type) < 1:
		push_warning("CrateOpener: no crates of type %s owned" % [crate_type])
		return {}

	# Consume crate
	game_manager.consume_crate(crate_type, 1)

	# Roll rarity
	var rarity: String = _roll_rarity(crate_def)

	# Roll cosmetic within rarity
	var reward_id: String = _roll_cosmetic(crate_def, rarity)

	# Duplicate protection: if owned, fall back to fish
	var already_owned: bool = game_manager.has_cosmetic(reward_id)
	if already_owned:
		# Currency fallback: award fish based on rarity
		var fallback_fish: int = _fish_fallback_for_rarity(rarity)
		game_manager.award_fish(fallback_fish, "crate_duplicate_%s" % [crate_type])
		crate_opened.emit(crate_type, reward_id, rarity)
		no_duplicates_available.emit(crate_type)
		return {
			"crate_type": crate_type,
			"reward_id": reward_id,
			"rarity": rarity,
			"duplicate": true,
			"fallback_fish": fallback_fish
		}

	# Grant cosmetic
	game_manager.acquire_cosmetic(reward_id, 1)
	crate_opened.emit(crate_type, reward_id, rarity)
	cosmetic_acquired.emit(reward_id)
	return {
		"crate_type": crate_type,
		"reward_id": reward_id,
		"rarity": rarity,
		"duplicate": false,
		"fallback_fish": 0
	}

func _roll_rarity(crate_def: CrateDefinition) -> String:
	var roll: float = randf() * 100.0
	var cumulative: float = 0.0
	cumulative += crate_def.common_chance
	if roll < cumulative:
		return "Common"
	cumulative += crate_def.uncommon_chance
	if roll < cumulative:
		return "Uncommon"
	cumulative += crate_def.rare_chance
	if roll < cumulative:
		return "Rare"
	cumulative += crate_def.epic_chance
	if roll < cumulative:
		return "Epic"
	return "Legendary"

func _roll_cosmetic(crate_def: CrateDefinition, rarity: String) -> String:
	var pool: Array = crate_def.get_cosmetics_for_rarity(rarity)
	if pool.size() == 0:
		return ""
	var idx: int = randi() % pool.size()
	return pool[idx]

func _fish_fallback_for_rarity(rarity: String) -> int:
	match rarity:
		"Common": return 10
		"Uncommon": return 25
		"Rare": return 50
		"Epic": return 100
		"Legendary": return 250
		_: return 5

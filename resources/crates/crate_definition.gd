@tool
class_name CrateDefinition extends Resource

@export var crate_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var rarity_table: Array = []  # Array of { rarity: String, chance: float, weight: float }

# Rarity probabilities (must sum to 100.0)
@export var common_chance: float = 50.0
@export var uncommon_chance: float = 27.0
@export var rare_chance: float = 15.0
@export var epic_chance: float = 7.0
@export var legendary_chance: float = 1.0

@export var common_cosmetics: Array = []
@export var uncommon_cosmetics: Array = []
@export var rare_cosmetics: Array = []
@export var epic_cosmetics: Array = []
@export var legendary_cosmetics: Array = []

func get_total_chance() -> float:
	return common_chance + uncommon_chance + rare_chance + epic_chance + legendary_chance

func is_valid_distribution() -> bool:
	return _approx(get_total_chance(), 100.0, 0.01)

func _approx(a: float, b: float, tolerance: float = 0.01) -> bool:
	return abs(a - b) <= tolerance

func get_cosmetics_for_rarity(rarity: String) -> Array:
	match rarity:
		"Common": return common_cosmetics
		"Uncommon": return uncommon_cosmetics
		"Rare": return rare_cosmetics
		"Epic": return epic_cosmetics
		"Legendary": return legendary_cosmetics
		_: return []

@tool
class_name CosmeticItem extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var slot: String = ""  # hat, goggles, scarf, skin, trail, landing_effect, emote, banner, title
@export var rarity: String = "Common"  # Common, Uncommon, Rare, Epic, Legendary
@export var unlock_cost: int = 0  # Fish cost for direct purchase (0 = crate-only)
@export var scene_path: String = ""  # res:// path to cosmetic scene
@export var preview_texture: String = ""  # res:// path to preview image
@export var is_unlocked_by_default: bool = false

func is_cosmetic_only() -> bool:
	return true

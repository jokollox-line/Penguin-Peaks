class_name WardrobeController extends Node

var ui_manager: UIManager
var audio_manager: AudioManager

@onready var btn_back: Button = $"/root/Wardrobe/RootPanel/HBoxContainer/RightPanel/BtnBack"
@onready var btn_equip: Button = $"/root/Wardrobe/RootPanel/HBoxContainer/RightPanel/EquipBtn"
@onready var fish_label: Label = $"/root/Wardrobe/RootPanel/HBoxContainer/RightPanel/FishLabel"

@onready var skin_tab: Button = $"/root/Wardrobe/RootPanel/HBoxContainer/LeftPanel/SlotTabs/SkinTab"
@onready var goggles_tab: Button = $"/root/Wardrobe/RootPanel/HBoxContainer/LeftPanel/SlotTabs/GogglesTab"
@onready var scarf_tab: Button = $"/root/Wardrobe/RootPanel/HBoxContainer/LeftPanel/SlotTabs/ScarfTab"
@onready var hat_tab: Button = $"/root/Wardrobe/RootPanel/HBoxContainer/LeftPanel/SlotTabs/HatTab"
@onready var cosmetic_list: ItemList = $"/root/Wardrobe/RootPanel/HBoxContainer/LeftPanel/CosmeticList"

var current_slot: String = "skin"

func _ready() -> void:
	var root: Node = get_tree().get_root()
	if ui_manager == null:
		ui_manager = root.get_node_or_null("UIManager") as UIManager
	if audio_manager == null:
		audio_manager = root.get_node_or_null("AudioManager") as AudioManager

	btn_back.pressed.connect(func(): ui_manager.show_main_menu())
	btn_equip.pressed.connect(_on_equip)

	skin_tab.pressed.connect(func(): _set_slot("skin"))
	goggles_tab.pressed.connect(func(): _set_slot("goggles"))
	scarf_tab.pressed.connect(func(): _set_slot("scarf"))
	hat_tab.pressed.connect(func(): _set_slot("hat"))

	cosmetic_list.item_selected.connect(func(idx: int): _on_cosmetic_selected(idx))

	_populate_list("skin")
	_update_fish_display()

func _set_slot(slot: String) -> void:
	current_slot = slot
	_populate_list(slot)
	btn_equip.disabled = true

func _populate_list(slot: String) -> void:
	cosmetic_list.clear()

	var cosmetics: Array = [
		{"id": "rookie_default_skin", "name": "Classic Rookie", "slot": "skin", "rarity": "Common"},
		{"id": "aviator_goggles", "name": "Aviator Goggles", "slot": "goggles", "rarity": "Common"},
		{"id": "red_scarf", "name": "Red Scarf", "slot": "scarf", "rarity": "Common"},
		{"id": "wool_hat", "name": "Wool Beanie", "slot": "hat", "rarity": "Common"},
		{"id": "sunglasses", "name": "Surf Shades", "slot": "goggles", "rarity": "Common"},
		{"id": "neck_scarf", "name": "Neck Gaiter", "slot": "scarf", "rarity": "Common"},
		{"id": "flat_cap", "name": "Flat Cap", "slot": "hat", "rarity": "Uncommon"},
		{"id": "goggle_gold", "name": "Gold Goggles", "slot": "goggles", "rarity": "Uncommon"},
		{"id": "knit_scarf", "name": "Knit Scarf", "slot": "scarf", "rarity": "Uncommon"},
		{"id": "ice_skin", "name": "Ice Skin", "slot": "skin", "rarity": "Rare"},
		{"id": "velvet_hat", "name": "Velvet Beret", "slot": "hat", "rarity": "Rare"},
		{"id": "rainbow_scarf", "name": "Rainbow Scarf", "slot": "scarf", "rarity": "Epic"},
		{"id": "crown_hat", "name": "Snow Crown", "slot": "hat", "rarity": "Legendary"},
	]

	var gm: Node = get_tree().get_root().get_node_or_null("GameManager")

	for item in cosmetics:
		if item["slot"] != slot:
			continue

		var owned: bool = true
		if gm != null and gm.has_method("has_cosmetic"):
			owned = gm.has_cosmetic(item["id"])

		var display_name: String = item["name"]
		if not owned:
			display_name += " (Locked)"
		cosmetic_list.add_item(display_name)
		cosmetic_list.set_item_tooltip(cosmetic_list.get_item_count() - 1, item["rarity"])

func _on_cosmetic_selected(index: int) -> void:
	btn_equip.disabled = false

func _on_equip() -> void:
	var selected_index: int = cosmetic_list.get_selected_index()
	if selected_index < 0:
		return

	var item_text: String = cosmetic_list.get_item_text(selected_index)
	var item_id: String = item_text.replace(" (Locked)", "")
	item_id = item_id.to_lower().replace(" ", "_")

	var gm: Node = get_tree().get_root().get_node_or_null("GameManager")
	if gm != null and gm.has_method("has_cosmetic"):
		if not gm.has_cosmetic(item_id):
			return
		if gm.has_method("equip_cosmetic"):
			gm.equip_cosmetic(current_slot, item_id)
			if audio_manager != null:
				audio_manager.play_ui("equip_item")

func _update_fish_display() -> void:
	var gm: Node = get_tree().get_root().get_node_or_null("GameManager")
	if gm != null and gm.has_method("get_fish"):
		fish_label.text = "Fish: %d" % [gm.get_fish()]

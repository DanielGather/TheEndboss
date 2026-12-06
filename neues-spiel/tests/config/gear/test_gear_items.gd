extends GutTest
## Die acht neutralen Teile (PRD Item-Affixe 4.2): je Item-Art eines, mit der Form der früheren
## Kupfer- und Eisenteile (der Brustpanzer mit der des Warlock-Brustpanzers), ohne feste Werte. Von
## Hand aus dem PRD.

const CONTENT_PATH: String = "res://src/config/game_content.tres"
const ICONS_PATH: String = "res://src/config/item_art_icons.tres"
const SLOT = GridEquipmentItemDef.EquipmentSlot
## ID: [Name, Item-Art, Form]
const PIECES: Dictionary[String, Array] = {
	"gear_head": ["Helm", SLOT.HEAD, ["XX", "XX"]],
	"gear_chest": ["Brustpanzer", SLOT.CHEST, ["XX", "XX", "XX"]],
	"gear_shoulders": ["Schulterplatten", SLOT.SHOULDERS, ["XXX"]],
	"gear_legs": ["Beinschienen", SLOT.LEGS, ["XX", "XX", "XX"]],
	"gear_hands": ["Handschuhe", SLOT.HANDS, ["XX", "XX"]],
	"gear_feet": ["Stiefel", SLOT.FEET, ["X.", "XX"]],
	"gear_neck": ["Amulett", SLOT.NECK, ["X", "X"]],
	"gear_ring": ["Ring", SLOT.RING, ["X"]],
}

var content: GameContent


func before_all() -> void:
	content = load(CONTENT_PATH) as GameContent


func _piece(item_id: String) -> GridEquipmentItemDef:
	return content.get_item(item_id) as GridEquipmentItemDef


func test_there_is_one_neutral_piece_for_every_gear_slot() -> void:
	var slots: Array[GridEquipmentItemDef.EquipmentSlot] = []
	for item_id: String in PIECES:
		var piece := _piece(item_id)
		assert_not_null(piece, item_id)
		if piece == null:
			continue
		assert_eq(piece.display_name, PIECES[item_id][0], item_id)
		assert_eq(piece.equipment_slot, PIECES[item_id][1], item_id)
		slots.append(piece.equipment_slot)

	for slot in GearAffixConfig.GEAR_SLOTS:
		assert_eq(slots.count(slot), 1, "Item-Art %d" % slot)


func test_every_piece_has_its_shape() -> void:
	for item_id: String in PIECES:
		assert_eq(_piece(item_id).shape.rows, PackedStringArray(PIECES[item_id][2]), item_id)
	assert_eq(_piece("gear_chest").shape.rows, _piece("warlock_chestplate").shape.rows)


func test_no_piece_has_fixed_values_or_a_frame() -> void:
	for item_id: String in PIECES:
		var piece := _piece(item_id)

		for stat_key: Stats.StatKey in Stats.StatKey.values():
			assert_eq(piece.stats.get_value(stat_key), 0.0, "%s %d" % [item_id, stat_key])
		assert_null(piece.frame, item_id)


func test_every_piece_has_a_picture_and_the_chest_has_its_own() -> void:
	var icons := load(ICONS_PATH) as ItemIconConfig
	for item_id: String in PIECES:
		assert_not_null(icons.get_texture("equip-%s" % item_id), item_id)

	assert_eq(
		icons.get_texture("equip-gear_chest").resource_path,
		"res://assets/items/equipment/gear_chest.png"
	)
	assert_eq(
		icons.get_texture("equip-gear_head").resource_path,
		"res://assets/items/equipment/gear_head.png"
	)


func test_every_piece_can_be_sold_and_cannot_be_upgraded() -> void:
	for item_id: String in PIECES:
		assert_eq(content.gold_config.loot_values.get(item_id, 0), 20, item_id)
		assert_eq(content.item_upgrade_config.get_steps(item_id).size(), 0, item_id)


func test_the_whole_content_is_valid_with_the_new_pieces_and_affixes() -> void:
	assert_not_null(content.gear_affixes, "gear_affixes fehlt im GameContent")
	assert_eq(content.validate(), [] as Array[String])

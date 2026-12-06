extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 4, Etappe 7): die acht Teile des
# Deathknight. Je ein Teil auf den Plätzen des Warlock-Sets, mit den Formen der Warlock-Teile und
# ohne feste Werte (jedes Stück würfelt sie, PRD Item-Affixe 4.1). Wie stark sie sind, stellt die
# Balancing-Leiter ein (Figur „Deathknight-Gear“ etwa 420); hier geht es um Vollständigkeit und
# Form.

const ITEMS_DIRECTORY: String = "res://src/config/items"
const LOOT_PATH: String = "res://src/config/boss_loot/deathknight_loot.tres"


## [ID, Platz, Form] der acht Teile.
func _expected_items() -> Array:
	var slot := GridEquipmentItemDef.EquipmentSlot
	return [
		["deathknight_helm", slot.HEAD, ["XX", "XX"]],
		["deathknight_harness", slot.CHEST, ["XX", "XX", "XX"]],
		["deathknight_greaves", slot.LEGS, ["XX", "XX", "XX"]],
		["deathknight_pauldrons", slot.SHOULDERS, ["XXX"]],
		["deathknight_gauntlets", slot.HANDS, ["XX", "XX"]],
		["deathknight_boots", slot.FEET, ["X.", "XX"]],
		["deathknight_amulet", slot.NECK, ["X"]],
		["deathknight_signet", slot.RING, ["X"]],
	]


func _load(item_id: String) -> GridEquipmentItemDef:
	return load("%s/%s.tres" % [ITEMS_DIRECTORY, item_id]) as GridEquipmentItemDef


func test_every_deathknight_item_is_valid_with_slot_and_shape() -> void:
	for expected: Array in _expected_items():
		var item := _load(expected[0])
		assert_not_null(item, expected[0])
		if item == null:
			continue
		assert_eq(item.validate(), [] as Array[String], item.id)
		assert_eq(item.id, expected[0])
		assert_true(item.display_name.begins_with("Todesritter-"), item.id)
		assert_eq(item.equipment_slot, expected[1], item.id)
		assert_eq(item.shape.rows, PackedStringArray(expected[2]), item.id)


func test_no_deathknight_item_has_fixed_values() -> void:
	# Seit dem Item-Umbau (PRD Item-Affixe 4.1) würfelt jedes Stück seine Werte.
	for expected: Array in _expected_items():
		var item := _load(expected[0])
		for key: Stats.StatKey in Stats.StatKey.values():
			assert_eq(item.stats.get_value(key), 0.0, "%s %s" % [item.id, Stats.get_key_name(key)])


func test_the_loot_table_offers_two_of_the_eight_items() -> void:
	var loot := load(LOOT_PATH) as BossLootTable

	assert_eq(loot.boss_id, "deathknight")
	assert_eq(loot.offered_item_count, 2)
	var dropped: Array[String] = []
	for drop in loot.drops:
		dropped.append(drop.item_id)
		assert_gt(drop.drop_chance, 0.0, drop.item_id)
	var expected: Array[String] = []
	for item: Array in _expected_items():
		expected.append(item[0])
	# Neu (PRD Stäbe/Runen/Passivbaum 4.3): dazu das Knochenzepter, ein Stab ohne Werte.
	expected.append("deathknight_staff")
	# Neu (Daniel, 30.11.2026): der zweite Stab, das Runenzepter.
	expected.append("deathknight_rune_staff")
	assert_eq(dropped, expected)

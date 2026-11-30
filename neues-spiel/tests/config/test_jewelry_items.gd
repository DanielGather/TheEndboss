extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 3 und 9): die drei Kupfer-Schmuckstücke. Die
# erwarteten Werte stammen aus der Tabelle des PRDs, nicht aus dem Code: Kupferring 1x1 RING
# +1,5 % Krit-Chance, Kupferkette 1x2 NECK +5 % Krit-Schaden, Kupfer-Siegelring 1x1 RING +1 %
# Krit-Chance und +3 % Krit-Schaden. Upgrades nach dem Muster der Kupferteile: drei Schritte mit
# +5 / +10 / +15 % und Kupferbarren.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const ITEMS_DIRECTORY: String = "res://src/config/items"
const SLOT := GridEquipmentItemDef.EquipmentSlot

# Zeile: ID, Name, Slot, Form, Krit-Chance, Krit-Schaden.
const EXPECTED_JEWELRY: Array[Array] = [
	["copper_ring", "Kupferring", SLOT.RING, ["X"], 0.015, 0.0],
	["copper_necklace", "Kupferkette", SLOT.NECK, ["X", "X"], 0.0, 0.05],
	["copper_signet_ring", "Kupfer-Siegelring", SLOT.RING, ["X"], 0.01, 0.03],
]
const EXPECTED_UPGRADE_COSTS: Dictionary[String, Array] = {
	"copper_ring": [2, 3, 5],
	"copper_necklace": [2, 4, 6],
	"copper_signet_ring": [2, 4, 6],
}


func _load_item(item_id: String) -> GridEquipmentItemDef:
	var item := load("%s/%s.tres" % [ITEMS_DIRECTORY, item_id]) as GridEquipmentItemDef
	assert_not_null(item, "%s lässt sich nicht laden" % item_id)
	return item


func test_the_jewelry_items_have_name_slot_shape_and_stats_of_the_prd() -> void:
	for expected: Array in EXPECTED_JEWELRY:
		var item := _load_item(expected[0])
		if item == null:
			continue
		assert_eq(item.display_name, expected[1], item.id)
		assert_eq(item.equipment_slot, expected[2], item.id)
		assert_eq(item.shape.rows, PackedStringArray(expected[3]), item.id)
		assert_eq(item.stats.crit_chance, expected[4], item.id)
		assert_eq(item.stats.crit_damage, expected[5], item.id)
		assert_eq(item.stats.max_hp, 0.0, item.id)
		assert_null(item.frame, "Schmuck ist kein Rahmen: %s" % item.id)
		assert_eq(item.validate(), [] as Array[String], item.id)


func test_every_jewelry_item_has_its_own_picture() -> void:
	# Bis zu den Formbildern (PRD Stäbe/Runen/Passivbaum 8.2) teilten sie sich "equip-ring" und
	# "equip-neck".
	assert_eq(_load_item("copper_ring").icon_ref, "equip-copper_ring")
	assert_eq(_load_item("copper_signet_ring").icon_ref, "equip-copper_signet_ring")
	assert_eq(_load_item("copper_necklace").icon_ref, "equip-copper_necklace")


func test_the_jewelry_is_part_of_the_real_content_and_the_content_is_valid() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	for expected: Array in EXPECTED_JEWELRY:
		assert_not_null(content.get_item(expected[0]), expected[0])
	assert_eq(content.validate(), [] as Array[String])


func test_every_jewelry_item_has_three_upgrade_steps_with_copper_ingots() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	for item_id: String in EXPECTED_UPGRADE_COSTS:
		var steps := content.item_upgrade_config.get_steps(item_id)
		assert_eq(steps.size(), 3, item_id)
		if steps.size() != 3:
			continue
		for step_index in 3:
			var step_label := "%s, Schritt %d" % [item_id, step_index + 1]
			assert_eq(steps[step_index].bonus_percent, [5.0, 10.0, 15.0][step_index], step_label)
			assert_eq(steps[step_index].cost.size(), 1, step_label)
			assert_eq(steps[step_index].cost[0].item_id, "ingot_copper", step_label)
			assert_eq(
				steps[step_index].cost[0].quantity,
				EXPECTED_UPGRADE_COSTS[item_id][step_index],
				step_label
			)

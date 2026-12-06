extends GutTest

# Neu, ohne TS-Vorlage: Die zehn Warlock-Teile (Boss-Beute) sind in TheIdle `BossLootDrop`s in
# boss-loot/warlock.loot.ts; Item-Definition, Stats und Dropchance stehen dort an einer Stelle.
# Hier sind es normale `GridEquipmentItemDef`-Ressourcen (`src/config/items/warlock_*.tres` mit den
# Pflichtfeldern `shape` und `stats`); die Dropchance steht in der Beutetabelle (Phase 4a, nächster
# Schritt). Dieser Test prüft die Werte der Ressourcen gegen warlock.loot.ts: Name, Icon, Art und
# Form; feste Stats haben die Teile seit dem Item-Umbau nicht mehr. Die Emoji-Icons der Referenz
# werden nicht übernommen (siehe NOTES.md, "Skills, Items und Rezepte als typisierte Klassen").

const ITEMS_DIRECTORY: String = "res://src/config/items"


## [ID, Name, icon_ref, Art, Form] aus warlock.loot.ts.
func _expected_items() -> Array:
	var slot := GridEquipmentItemDef.EquipmentSlot
	return [
		["warlock_helm", "Warlock-Helm", "equip-head", slot.HEAD, ["XX", "XX"]],
		[
			"warlock_chestplate",
			"Warlock-Brustpanzer",
			"equip-chest",
			slot.CHEST,
			["XX", "XX", "XX"]
		],
		["warlock_trousers", "Warlock-Hose", "equip-legs", slot.LEGS, ["XX", "XX", "XX"]],
		["warlock_gloves", "Warlock-Handschuhe", "equip-hands", slot.HANDS, ["XX", "XX"]],
		["warlock_claws", "Warlock-Klauen", "equip-hands", slot.HANDS, ["XX", "XX"]],
		["warlock_boots", "Warlock-Stiefel", "equip-feet", slot.FEET, ["XX"]],
		["warlock_treads", "Warlock-Schreiter", "equip-feet", slot.FEET, ["X.", "XX"]],
		[
			"warlock_pauldrons",
			"Warlock-Schulterplatten",
			"equip-shoulders",
			slot.SHOULDERS,
			["XXX"]
		],
		["warlock_necklace", "Warlock-Halskette", "equip-neck", slot.NECK, ["X"]],
		["warlock_ring", "Warlock-Ring", "equip-ring", slot.RING, ["X"]],
	]


func _load_warlock_items() -> Dictionary[String, GridEquipmentItemDef]:
	var warlock_by_id: Dictionary[String, GridEquipmentItemDef] = {}
	for loaded_item in ResourceScan.load_all_of_class(ITEMS_DIRECTORY, GridEquipmentItemDef):
		var equipment := loaded_item as GridEquipmentItemDef
		if equipment.id.begins_with("warlock_"):
			warlock_by_id[equipment.id] = equipment
	return warlock_by_id


func test_there_are_exactly_the_ten_warlock_items_of_the_reference_project() -> void:
	var found_ids := _load_warlock_items().keys()
	found_ids.sort()

	var expected_ids: Array = []
	for expected: Array in _expected_items():
		expected_ids.append(expected[0])
	expected_ids.sort()
	assert_eq(found_ids, expected_ids)
	assert_eq(found_ids.size(), 10)


func test_every_warlock_item_is_valid() -> void:
	for warlock_item: GridEquipmentItemDef in _load_warlock_items().values():
		assert_eq(warlock_item.validate(), [] as Array[String], warlock_item.id)


func test_every_warlock_item_has_name_icon_slot_and_shape_of_the_reference_project() -> void:
	var warlock_by_id := _load_warlock_items()

	for expected: Array in _expected_items():
		var item_id: String = expected[0]
		assert_has(warlock_by_id, item_id)
		if not warlock_by_id.has(item_id):
			continue
		var equipment := warlock_by_id[item_id]
		assert_eq(equipment.display_name, expected[1], item_id)
		# Seit den Formbildern (PRD Stäbe/Runen/Passivbaum 8.2) hat jedes Teil sein eigenes Bild;
		# `expected[2]` nennt weiter das Symbol der Referenz.
		assert_eq(equipment.icon_ref, "equip-%s" % item_id, item_id)
		assert_eq(equipment.equipment_slot, expected[3], item_id)
		assert_eq(equipment.shape.rows, PackedStringArray(expected[4]), item_id)


func test_no_warlock_item_has_fixed_values() -> void:
	# Seit dem Item-Umbau (PRD Item-Affixe 4.1) würfelt jedes Stück seine Werte; die festen Werte
	# aus warlock.loot.ts gibt es nicht mehr.
	var warlock_by_id := _load_warlock_items()

	for expected: Array in _expected_items():
		var item_id: String = expected[0]
		if not warlock_by_id.has(item_id):
			fail_test("Item fehlt: %s" % item_id)
			continue
		for stat_key: Stats.StatKey in Stats.StatKey.values():
			assert_eq(
				warlock_by_id[item_id].stats.get_value(stat_key),
				0.0,
				"%s %s" % [item_id, Stats.get_key_name(stat_key)]
			)

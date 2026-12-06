extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (Beschluss 7 und der Beschluss zur Reparatur, siehe NOTES.md): `from_dict`
# lehnt Items ab, die in einem Raster nichts zu suchen haben (unbekannte Item-ID, Item ohne Form,
# Nicht-Ausrüstung), und Instanz-IDs, die den nächsten Fund kollidieren ließen. Danach repariert es
# die Raster wie `withRepairedGrids` der Referenz: Items, die nach einer Änderung der Formen über
# den Rand ragen oder überlappen, rücken an die erste freie Stelle
# (`InventoryGrid.repair_grid_layouts` bleibt 1:1 wie in der Referenz).
#
# Seit Schema 7 prüft das auch die Taschen-Inhalte: jedes Item muss in den Filter seines Containers
# passen (nur Ausrüstung im aktiven Raster, keine Tasche in einer Tasche), die Stückzahl liegt
# zwischen 1 und der Stapelgröße, und ein Inhalt gehört zu einer Tasche im Lager.
#
# Codes: SAVE_UNKNOWN_ITEM, GRID_UNKNOWN_ITEM (aus dem Raster: "keine Form"),
# GRID_DUPLICATE_INSTANCE
# (aus dem Raster), SAVE_CONTAINER_REJECTS_ITEM, SAVE_INVALID_STACK_COUNT,
# SAVE_BAG_CONTENTS_UNKNOWN_BAG und SAVE_INSTANCE_ID_NOT_ISSUED.
#
# Instanz-IDs: `crafted-N` nur mit N < equipment_crafted_count, `boss-loot-N` nur mit N <
# boss_loot_claim_count, `stack-N` nur mit N < next_stack_number (SaveFixture.rich_save: 2
# gefertigt, 1 abgeholt, 2 Stapel); andere Präfixe, z. B. die der Starter-Items, sind davon
# ausgenommen.

# Unbekannte, formlose und falsche Items


func test_an_unknown_item_in_a_grid_is_rejected() -> void:
	for grid_key: String in ["active_grid", "storage_grid"]:
		var document := SaveFixture.rich_document()
		document[grid_key][0]["item_id"] = "does_not_exist"

		var outcome := read_document(document)

		assert_rejected(outcome, ErrorCodes.SAVE_UNKNOWN_ITEM, "does_not_exist")


func test_an_equipment_item_without_a_shape_in_a_grid_is_rejected() -> void:
	# Nach GameContent.validate() unmöglich; hier mit einem absichtlich kaputten Inhalt.
	var content := ContentFixture.build_content()
	var document := SaveData.create_new(content).to_dict()
	(content.items[2] as GridEquipmentItemDef).shape = null

	assert_rejected(read_document(document, content), ErrorCodes.GRID_UNKNOWN_ITEM, "iron_hat")


func test_an_equipment_item_with_an_invalid_shape_in_a_grid_is_rejected() -> void:
	var content := ContentFixture.build_content()
	var document := SaveData.create_new(content).to_dict()
	(content.items[2] as GridEquipmentItemDef).shape = ItemShape.from_rows(
		PackedStringArray(["X", "XX"])
	)

	assert_rejected(read_document(document, content), ErrorCodes.GRID_UNKNOWN_ITEM, "iron_hat")


# Doppelte Instanz-IDs


func test_the_same_instance_id_twice_in_one_grid_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][1]["instance_id"] = "starter-0-iron_hat"

	assert_rejected(
		read_document(document), ErrorCodes.GRID_DUPLICATE_INSTANCE, "starter-0-iron_hat"
	)


func test_the_same_instance_id_in_both_grids_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][1]["instance_id"] = "crafted-0"

	assert_rejected(read_document(document), ErrorCodes.GRID_DUPLICATE_INSTANCE, "crafted-0")


# Instanz-IDs und Zähler


func test_a_crafted_id_the_counter_has_not_reached_is_rejected() -> void:
	# equipment_crafted_count ist 2: crafted-0 und crafted-1 sind vergeben, die nächste Schmiede
	# vergäbe crafted-2.
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["instance_id"] = "crafted-2"

	assert_rejected(read_document(document), ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "crafted-2")


func test_a_crafted_id_below_the_counter_is_accepted() -> void:
	var save_data := assert_loaded(read_document(SaveFixture.rich_document()))

	assert_eq(save_data.storage_grid[1].instance_id, "crafted-1")


func test_a_boss_loot_id_the_counter_has_not_reached_is_rejected() -> void:
	# boss_loot_claim_count ist 1: boss-loot-0 ist vergeben, der nächste Claim vergäbe boss-loot-1.
	var document := SaveFixture.rich_document()
	document["storage_grid"][2]["instance_id"] = "boss-loot-1"
	document["item_upgrades"].erase("boss-loot-0")

	assert_rejected(read_document(document), ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "boss-loot-1")


func test_a_boss_loot_id_below_a_raised_counter_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["storage_grid"][2]["instance_id"] = "boss-loot-4"
	document["item_upgrades"].erase("boss-loot-0")
	document["boss_loot_claim_count"] = 5

	assert_loaded(read_document(document))


func test_the_counter_of_one_source_does_not_cover_the_ids_of_the_other() -> void:
	# crafted-count 2 deckt boss-loot-1 nicht, claim-count 1 deckt crafted-1 nicht.
	var crafted_document := SaveFixture.rich_document()
	crafted_document["account_stats"]["equipment_crafted_count"] = 1
	var boss_loot_document := SaveFixture.rich_document()
	boss_loot_document["boss_loot_claim_count"] = 0

	assert_rejected(
		read_document(crafted_document), ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "crafted-1"
	)
	assert_rejected(
		read_document(boss_loot_document), ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "boss-loot-0"
	)


func test_an_id_with_a_reserved_prefix_and_no_clean_number_is_rejected() -> void:
	for odd_id: String in ["crafted-", "crafted-abc", "crafted-01", "crafted--1", "crafted-+1"]:
		var document := SaveFixture.rich_document()
		document["active_grid"][0]["instance_id"] = odd_id

		var outcome := read_document(document)

		assert_rejected(outcome, ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, odd_id)


func test_ids_with_other_prefixes_are_not_checked_against_a_counter() -> void:
	for free_id: String in ["starter-99-iron_hat", "my-hat", "crafted", "boss-loot"]:
		var document := SaveFixture.rich_document()
		document["storage_grid"][0]["instance_id"] = free_id

		var outcome := read_document(document)

		assert_loaded(outcome)


func test_a_reserved_id_in_the_active_grid_is_checked_too() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["instance_id"] = "boss-loot-3"
	document["item_upgrades"].erase("crafted-0")

	assert_rejected(read_document(document), ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "boss-loot-3")


# Die erste Ablehnung in der Reihenfolge der Prüfungen


func test_the_checks_run_in_the_order_containers_ids_upgrades() -> void:
	# Ein Skill-Level prüft nur noch der `SaveDictReader` (ab 1); ein Höchstlevel gibt es nicht
	# mehr, die Stationen haben kein Level (Daniel, 06.12.2026).
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["level"] = 99
	document["storage_grid"][0]["item_id"] = "does_not_exist"
	document["item_upgrades"]["crafted-1000"] = 1
	assert_rejected(read_document(document), ErrorCodes.SAVE_UNKNOWN_ITEM, "does_not_exist")

	document["storage_grid"][0]["item_id"] = "iron_hat"
	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE, "crafted-1000"
	)


# Reparatur der Raster nach erfolgreicher Prüfung


func test_a_valid_layout_is_kept_as_it_is() -> void:
	var save_data := assert_loaded(read_document(SaveFixture.rich_document()))

	assert_eq(GridFixture.describe(save_data.active_grid), ["crafted-0:iron_hat@0,0/0"])
	assert_eq(
		GridFixture.describe(save_data.storage_grid),
		[
			"starter-0-iron_hat:iron_hat@0,0/0",
			"crafted-1:copper_gloves@2,0/0",
			"boss-loot-0:warlock_ring@4,0/0",
			"starter-bag-0-bag_ore:bag_ore@5,0/0",
			"stack-0:ingot_copper@0,2/0"
		]
	)


func test_an_item_that_overlaps_another_moves_to_the_first_free_spot_of_its_grid() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"] = [
		_grid_entry("starter-8-a", "iron_hat", 0, 0), _grid_entry("starter-9-b", "iron_hat", 0, 0)
	]
	document["item_upgrades"] = {}

	var save_data := assert_loaded(read_document(document))

	assert_eq(
		GridFixture.describe(save_data.active_grid),
		["starter-8-a:iron_hat@0,0/0", "starter-9-b:iron_hat@2,0/0"]
	)


func test_an_item_that_sticks_out_of_its_grid_moves_to_the_first_free_spot() -> void:
	# iron_hat ist 2 Spalten breit, das aktive Raster 8 Spalten: Spalte 7 reicht über den Rand.
	var document := SaveFixture.rich_document()
	document["active_grid"] = [_grid_entry("starter-8-a", "iron_hat", 7, 0)]
	document["item_upgrades"] = {}

	var save_data := assert_loaded(read_document(document))

	assert_eq(GridFixture.describe(save_data.active_grid), ["starter-8-a:iron_hat@0,0/0"])


func test_an_item_that_fits_nowhere_in_the_active_grid_moves_to_the_storage() -> void:
	# 8 x 6 Zellen fassen zwölf 2 x 2-Helme; der dreizehnte (auf dem ersten) muss ins Lager.
	var active_entries := []
	for hat_index in 12:
		active_entries.append(
			_grid_entry(
				"starter-%d-h" % hat_index,
				"iron_hat",
				(hat_index % 4) * 2,
				floori(hat_index / 4.0) * 2
			)
		)
	active_entries.append(_grid_entry("starter-12-h", "iron_hat", 0, 0))
	var document := SaveFixture.rich_document()
	document["active_grid"] = active_entries
	document["storage_grid"] = []
	document["bag_contents"] = {}
	document["item_upgrades"] = {}

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.active_grid.size(), 12)
	assert_eq(GridFixture.describe(save_data.storage_grid), ["starter-12-h:iron_hat@0,0/0"])


func test_repairing_loses_no_item_and_keeps_every_instance_id_and_upgrade() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"] = [
		_grid_entry("crafted-0", "iron_hat", 0, 0), _grid_entry("crafted-1", "iron_hat", 0, 0)
	]
	document["storage_grid"] = []
	document["bag_contents"] = {}
	document["item_upgrades"] = {"crafted-0": 2, "crafted-1": 3}

	var save_data := assert_loaded(read_document(document))

	var instance_ids: Array[String] = []
	for grid_entry in save_data.get_all_grid_entries():
		instance_ids.append(grid_entry.instance_id)
	instance_ids.sort()
	assert_eq(instance_ids, ["crafted-0", "crafted-1"] as Array[String])
	assert_eq(save_data.item_upgrades, {"crafted-0": 2, "crafted-1": 3})


func _grid_entry(instance_id: String, item_id: String, column: int, row: int) -> Dictionary:
	return {
		"instance_id": instance_id,
		"item_id": item_id,
		"column": column,
		"row": row,
		"rotation_quarter_turns": 0,
		"mirrored": false,
		"count": 1,
	}

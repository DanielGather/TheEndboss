extends SaveReaderTestCase

# Neu (PRD Inventar 5.1, 6): Die Umstellung von Schema-Version 7 auf 8. `SaveMigration` merkt nur
# vor, dass die Starter-Stationen noch ins Lager gehören; `SaveData.from_dict` legt sie an, wenn
# das Dokument von Version 7 oder älter kam, und lässt ein Dokument der aktuellen Version, wie es
# ist. Die älteren Stufen stehen in test_save_migration.gd und test_save_migration_bags.gd.

const STATION_ID := "starter-station-0-station_smelter"


## Ein Spielstand, wie ihn die Version 7 geschrieben hat: ohne Station im Lager.
func _version_7_document() -> Dictionary:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 7
	document["storage_grid"].resize(3)
	document["bag_contents"] = {}
	return document


func _content_with_starter_station() -> GameContent:
	var content := SaveFixture.load_content()
	content.inventory_grid_config.starter_station_item_ids = ["station_smelter"] as Array[String]
	return content


func _station_ids(save_data: SaveData) -> Array[String]:
	var station_ids: Array[String] = []
	for storage_entry in save_data.storage_grid:
		if storage_entry.item_id == "station_smelter":
			station_ids.append(storage_entry.instance_id)
	return station_ids


func test_the_migration_notes_that_the_starter_stations_are_due() -> void:
	var upgraded: Dictionary = SaveMigration.upgrade(_version_7_document())

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_true(upgraded["add_starter_stations"])


func test_the_migration_to_version_8_is_idempotent() -> void:
	var once: Dictionary = SaveMigration.upgrade(_version_7_document())

	assert_eq(SaveMigration.upgrade(once), once)


func test_a_version_7_document_gets_the_smelter_in_the_storage() -> void:
	var save_data := assert_loaded(
		read_document(_version_7_document(), _content_with_starter_station())
	)

	assert_eq(_station_ids(save_data), [STATION_ID] as Array[String])


func test_a_version_6_document_gets_the_bags_the_material_and_the_smelter() -> void:
	var document := _version_7_document()
	document["schema_version"] = 6
	document.erase("bag_contents")
	document.erase("next_stack_number")
	for grid_key: String in ["active_grid", "storage_grid"]:
		for grid_entry: Dictionary in document[grid_key]:
			grid_entry.erase("count")
	document["inventory"] = {"raw_ore_copper": 120}
	var content := _content_with_starter_station()
	content.inventory_grid_config.starter_bag_item_ids = ["bag_ore"] as Array[String]

	var save_data := assert_loaded(read_document(document, content))

	assert_eq(_station_ids(save_data), [STATION_ID] as Array[String])
	assert_eq(SaveFixture.material_quantities(save_data.holdings, content)["raw_ore_copper"], 120)


func test_a_document_of_the_current_version_gets_no_station_added() -> void:
	var document := SaveFixture.rich_document()

	var save_data := assert_loaded(read_document(document, _content_with_starter_station()))

	assert_eq(_station_ids(save_data).size(), 0)


func test_a_station_that_is_there_already_is_not_added_twice() -> void:
	var document := _version_7_document()
	(
		document["storage_grid"]
		. append(
			{
				"instance_id": STATION_ID,
				"item_id": "station_smelter",
				"column": 6,
				"row": 6,
				"rotation_quarter_turns": 0,
				"mirrored": false,
				"count": 1,
			}
		)
	)

	var save_data := assert_loaded(read_document(document, _content_with_starter_station()))

	assert_eq(_station_ids(save_data), [STATION_ID] as Array[String])


func test_a_new_character_has_the_smelter_in_the_storage() -> void:
	var save_data := SaveData.create_new(_content_with_starter_station())

	assert_eq(_station_ids(save_data), [STATION_ID] as Array[String])


func test_the_contents_of_the_compartments_survive_the_roundtrip() -> void:
	var holdings := SmelterFixture.holdings([["raw_ore_copper", 30]], [["glow_coal", 2]])
	var save_data := SaveData.create_new(SmelterFixture.content()).with_holdings(holdings)

	var loaded := assert_loaded(read_document(save_data.to_dict(), SmelterFixture.content()))

	assert_eq(
		SmelterFixture.count_in(loaded.holdings, SmelterFixture.INPUT_ID, "raw_ore_copper"), 30
	)
	assert_eq(SmelterFixture.count_in(loaded.holdings, SmelterFixture.ADDITIVE_ID, "glow_coal"), 2)


func test_a_compartment_of_a_station_that_is_gone_is_rejected() -> void:
	var holdings := SmelterFixture.holdings([["raw_ore_copper", 30]])
	var without_station := holdings.with_storage_grid([] as Array[GridItemEntry])
	var save_data := SaveData.create_new(SmelterFixture.content()).with_holdings(without_station)

	var outcome := read_document(save_data.to_dict(), SmelterFixture.content())

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_BAG_CONTENTS_UNKNOWN_BAG)


func test_a_compartment_that_refuses_the_item_is_rejected() -> void:
	var holdings := SmelterFixture.holdings([["ingot_copper", 3]])
	var save_data := SaveData.create_new(SmelterFixture.content()).with_holdings(holdings)

	var outcome := read_document(save_data.to_dict(), SmelterFixture.content())

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM)


func test_a_version_8_document_gets_the_forge_but_keeps_the_smelter() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 8
	document["storage_grid"].resize(3)
	document["bag_contents"] = {}
	(
		document["storage_grid"]
		. append(
			{
				"instance_id": STATION_ID,
				"item_id": "station_smelter",
				"column": 6,
				"row": 6,
				"rotation_quarter_turns": 0,
				"mirrored": false,
				"count": 1,
			}
		)
	)
	var content := _content_with_starter_station()
	content.inventory_grid_config.starter_station_item_ids = (
		["station_smelter", "station_forge"] as Array[String]
	)

	var save_data := assert_loaded(read_document(document, content))

	var station_ids: Array[String] = []
	for storage_entry in save_data.storage_grid:
		if storage_entry.item_id.begins_with("station_"):
			station_ids.append(storage_entry.item_id)
	station_ids.sort()
	assert_eq(station_ids, ["station_forge", "station_smelter"] as Array[String])

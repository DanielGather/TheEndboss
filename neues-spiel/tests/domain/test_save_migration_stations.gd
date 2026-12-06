extends SaveReaderTestCase

# Neu (PRD Inventar 5.1, 6): Stationen liegen im Lager, ihre Fächer stehen wie Taschen in
# `bag_contents`. Die Starter-Stationen bekommt nur ein neuer Charakter; `SaveData.from_dict` lässt
# ein Dokument, wie es ist. Die Umstellung von Schema-Version 7 auf 8, die sie älteren
# Spielständen nachreichte, ist mit der Kette der Migrationen am 06.12.2026 entfallen.

const STATION_ID := "starter-station-0-station_smelter"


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


func test_a_document_of_the_current_version_gets_no_station_added() -> void:
	var document := SaveFixture.rich_document()

	var save_data := assert_loaded(read_document(document, _content_with_starter_station()))

	assert_eq(_station_ids(save_data).size(), 0)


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

extends SaveReaderTestCase

# Neu (PRD_Dungeon_Skalierung 13.1 und Akzeptanzkriterium 23): Der Fortschritt je Dungeon steht im
# Spielstand (Schema 3): Schreiben, Lesen, Rundreise durch JSON, Prüfung der Werte und die Migration
# älterer Dokumente (Version 2 und 1) ohne Fortschrittsdaten.


func _save_with_progress() -> SaveData:
	var progress: Dictionary[String, DungeonProgressEntry] = {
		"crypt": DungeonProgressEntry.create(7, 8), "tower": DungeonProgressEntry.create(0, 1)
	}
	return SaveFixture.rich_save().with_dungeon_progress(progress)


func test_a_new_character_has_no_dungeon_progress() -> void:
	var save_data := SaveData.create_new(SaveFixture.load_content())

	assert_true(save_data.dungeon_progress.is_empty())
	assert_eq(save_data.to_dict()["dungeon_progress"], {})


func test_the_progress_is_written_per_dungeon() -> void:
	var document := _save_with_progress().to_dict()

	assert_eq(
		document["dungeon_progress"]["crypt"], {"highest_cleared_tier": 7, "last_selected_tier": 8}
	)
	assert_eq(
		document["dungeon_progress"]["tower"], {"highest_cleared_tier": 0, "last_selected_tier": 1}
	)


func test_the_progress_survives_the_round_trip_through_json() -> void:
	var original := _save_with_progress()

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_eq(reloaded.dungeon_progress["crypt"].highest_cleared_tier, 7)
	assert_eq(reloaded.dungeon_progress["crypt"].last_selected_tier, 8)
	assert_eq(reloaded.to_dict(), original.to_dict())


func test_replacing_the_progress_keeps_every_other_part_and_the_original() -> void:
	var original := SaveFixture.rich_save()

	var changed := original.with_dungeon_progress(
		{"crypt": DungeonProgressEntry.create(1, 1)} as Dictionary[String, DungeonProgressEntry]
	)

	assert_true(original.dungeon_progress.is_empty())
	assert_same(changed.holdings, original.holdings)
	assert_eq(changed.boss_records, original.boss_records)
	assert_eq(changed.boss_loot_claim_count, original.boss_loot_claim_count)
	assert_eq(changed.item_upgrades, original.item_upgrades)


func test_every_other_replacement_keeps_the_progress() -> void:
	var save_data := _save_with_progress()

	var changed := (
		save_data
		. with_boss_loot_claim_count(5)
		. with_holdings(ItemHoldings.create_empty())
		. with_item_upgrades({} as Dictionary[String, int])
	)

	assert_eq(changed.dungeon_progress, save_data.dungeon_progress)


func test_a_version_2_document_without_progress_loads_with_an_empty_progress() -> void:
	var document := SaveFixture.rich_document()
	document.erase("dungeon_progress")
	document["schema_version"] = 2

	var save_data := assert_loaded(read_document(document))

	assert_true(save_data.dungeon_progress.is_empty())
	assert_eq(save_data.to_dict()["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(save_data.holdings.count_of("raw_ore_copper"), 12)


func test_a_document_without_the_progress_field_in_version_3_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document.erase("dungeon_progress")

	assert_false(read_structure(document).is_ok)


func test_negative_or_too_low_tiers_are_rejected() -> void:
	for invalid_entry: Dictionary in [
		{"highest_cleared_tier": -1, "last_selected_tier": 1},
		{"highest_cleared_tier": 0, "last_selected_tier": 0},
	]:
		var document := SaveFixture.rich_document()
		document["dungeon_progress"] = {"crypt": invalid_entry}

		assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_DUNGEON_PROGRESS, "crypt")


func test_a_broken_form_of_the_progress_is_rejected_as_structure() -> void:
	for broken_progress: Variant in [
		[],
		{"crypt": 5},
		{"crypt": {"highest_cleared_tier": 1}},
		{"crypt": {"highest_cleared_tier": "1", "last_selected_tier": 1}},
		{"": {"highest_cleared_tier": 1, "last_selected_tier": 1}},
	]:
		var document := SaveFixture.rich_document()
		document["dungeon_progress"] = broken_progress

		var outcome := read_structure(document)

		assert_false(outcome.is_ok, "erwartet eine Ablehnung für %s" % [broken_progress])
		assert_eq(outcome.code, ErrorCodes.SAVE_INVALID_STRUCTURE)


func test_a_version_1_document_is_migrated_through_all_steps() -> void:
	var text := FileAccess.get_file_as_string("res://tests/domain/fixtures/savegame_v1.json")
	if text.is_empty():
		pending("kein Version-1-Fixture")
		return

	var save_data := assert_loaded(read_document(JSON.parse_string(text)))

	assert_true(save_data.dungeon_progress.is_empty())
	assert_eq(save_data.to_dict()["schema_version"], SaveData.SCHEMA_VERSION)

extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (TheIdle hat keine Spielstand-Migrationen im Spiel): `SaveMigration` hebt ein
# Dokument der Version 1 auf Version 2 (Bestzeiten, Dungeon-Bestwerte, Spielzeit), bevor
# `SaveDictReader` es liest. Das Fixture `fixtures/savegame_v1.json` ist ein Spielstand, wie ihn
# die Version 1 geschrieben hat.

const FIXTURE_PATH: String = "res://tests/domain/fixtures/savegame_v1.json"


func _load_v1_document() -> Dictionary:
	var text := FileAccess.get_file_as_string(FIXTURE_PATH)
	var document: Variant = JSON.parse_string(text)
	assert_true(typeof(document) == TYPE_DICTIONARY, "das Fixture ist ein JSON-Objekt")
	return document


func test_a_version_1_document_loads_as_version_2_with_empty_values() -> void:
	var outcome := read_document(_load_v1_document())

	var save_data := assert_loaded(outcome)
	assert_eq(save_data.account_stats.dungeon_best_survival_ms, 0)
	assert_eq(save_data.account_stats.dungeon_best_kills, 0)
	assert_eq(save_data.account_stats.play_time_ms, 0)
	var warlock: BossRecord = save_data.boss_records["warlock"]
	assert_eq([warlock.attempts, warlock.wins], [5, 2])
	assert_eq([warlock.best_time_ms, warlock.best_time_at_unix], [-1, 0])
	assert_eq(warlock.best_time_build, "")


func test_a_migrated_document_keeps_everything_it_had() -> void:
	var save_data := assert_loaded(read_document(_load_v1_document()))

	assert_eq(save_data.account_stats.equipment_crafted_count, 2)
	assert_eq(save_data.account_stats.total_damage_dealt, 480.5)
	assert_eq(save_data.account_stats.dungeon_kill_count, 17)
	assert_eq(save_data.inventory["raw_ore_copper"], 12)
	assert_eq(save_data.get_all_grid_entries().size(), 4)
	assert_eq(save_data.boss_records["deathknight"].attempts, 1)
	assert_eq(save_data.boss_loot_claim_count, 1)


func test_a_migrated_save_is_written_as_version_2() -> void:
	var save_data := assert_loaded(read_document(_load_v1_document()))

	assert_eq(save_data.to_dict()["schema_version"], 2)


func test_the_json_round_trip_of_a_version_1_file_loads_too() -> void:
	var text := FileAccess.get_file_as_string(FIXTURE_PATH)

	var save_data := assert_loaded(read_document(JSON.parse_string(text)))

	assert_eq(save_data.boss_records["warlock"].wins, 2)


func test_a_version_2_document_survives_the_round_trip_unchanged() -> void:
	var original := SaveFixture.rich_save()

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_eq(reloaded.to_dict(), original.to_dict())


func test_the_migration_does_not_change_the_given_document() -> void:
	var document := _load_v1_document()
	var copy := document.duplicate(true)

	SaveMigration.upgrade(document)

	assert_eq(document, copy)


func test_a_document_of_the_current_version_stays_as_it_is() -> void:
	var document := SaveFixture.rich_document()

	assert_eq(SaveMigration.upgrade(document), document)


func test_an_unknown_version_stays_unchanged_and_is_rejected() -> void:
	var future_document := SaveFixture.rich_document()
	future_document["schema_version"] = 3

	assert_eq(SaveMigration.upgrade(future_document), future_document)
	assert_rejected(read_structure(future_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "3")


func test_a_broken_version_1_document_is_still_rejected_by_the_reader() -> void:
	var document := _load_v1_document()
	document["account_stats"] = 5

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "account_stats")

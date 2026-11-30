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
	assert_eq(save_data.holdings.count_of("raw_ore_copper"), 12)
	assert_eq(save_data.holdings.count_of("ingot_copper"), 4)
	assert_eq(save_data.get_all_grid_entries().size(), 6, "4 Items und 2 Stapel (Erz, Barren)")
	assert_eq(save_data.boss_records["deathknight"].attempts, 1)
	assert_eq(save_data.boss_loot_claim_count, 1)


func test_a_migrated_save_is_written_as_the_current_version() -> void:
	var save_data := assert_loaded(read_document(_load_v1_document()))

	assert_eq(save_data.to_dict()["schema_version"], SaveData.SCHEMA_VERSION)


func _version_3_document() -> Dictionary:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 3
	for grid_key: String in ["active_grid", "storage_grid"]:
		for grid_entry: Dictionary in document[grid_key]:
			grid_entry.erase("mirrored")
	document["skills"].erase("jewelcrafting")
	return document


func test_a_version_3_document_gets_mirrored_false_on_every_item() -> void:
	var save_data := assert_loaded(read_document(_version_3_document()))

	assert_eq(save_data.get_all_grid_entries().size(), 7)
	for grid_entry in save_data.get_all_grid_entries():
		assert_false(grid_entry.is_mirrored, grid_entry.instance_id)
	assert_eq(save_data.to_dict()["schema_version"], SaveData.SCHEMA_VERSION)


func test_a_version_4_document_with_mirroring_but_without_jewelcrafting_is_migrated() -> void:
	# Ein Spielstand, wie ihn die Version 4 vor dem Juwelier geschrieben hat.
	var document := SaveFixture.rich_document()
	document["schema_version"] = 4
	document["skills"].erase("jewelcrafting")

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.skills.jewelcrafting.level, 1)
	assert_eq(save_data.skills.jewelcrafting.xp, 0)
	assert_eq(save_data.skills.smithing.level, 2)
	assert_eq(save_data.to_dict()["schema_version"], SaveData.SCHEMA_VERSION)


func test_a_version_4_document_keeps_an_existing_jewelcrafting_entry() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 4
	document["skills"]["jewelcrafting"] = {"level": 7, "xp": 12}

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.skills.jewelcrafting.level, 7)


func test_a_version_3_document_gets_jewelcrafting_at_level_1_without_xp() -> void:
	var migrated: Dictionary = SaveMigration.upgrade(_version_3_document())

	assert_eq(migrated["skills"]["jewelcrafting"], {"level": 1, "xp": 0})
	var save_data := assert_loaded(read_document(_version_3_document()))
	assert_eq(save_data.skills.jewelcrafting.level, 1)
	assert_eq(save_data.skills.jewelcrafting.xp, 0)
	assert_eq(save_data.skills.smithing.level, 2, "die anderen Skills bleiben")


func test_a_version_1_document_loads_with_jewelcrafting_too() -> void:
	var save_data := assert_loaded(read_document(_load_v1_document()))

	assert_eq(save_data.skills.jewelcrafting.level, 1)


func test_the_jewelcrafting_progress_survives_saving_and_loading() -> void:
	var original := SaveFixture.rich_save().with_skills(
		SkillSet.create_initial().with_progress(
			Skills.SkillType.JEWELCRAFTING, SkillProgress.create(3, 150)
		)
	)

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_eq(reloaded.skills.jewelcrafting.level, 3)
	assert_eq(reloaded.skills.jewelcrafting.xp, 150)


func test_a_document_that_already_has_jewelcrafting_keeps_it_in_the_migration() -> void:
	var document := _version_3_document()
	document["skills"]["jewelcrafting"] = {"level": 4, "xp": 99}

	var migrated: Dictionary = SaveMigration.upgrade(document)

	assert_eq(migrated["skills"]["jewelcrafting"], {"level": 4, "xp": 99})


func test_migrating_to_version_4_twice_changes_nothing_more() -> void:
	var once: Variant = SaveMigration.upgrade(_version_3_document())

	assert_eq(SaveMigration.upgrade(once), once)


func test_a_mirrored_item_stays_mirrored_after_saving_and_loading() -> void:
	var original := SaveFixture.rich_save()
	original.active_grid[0] = SaveFixture.entry("crafted-0", "iron_hat", 0, 0, 1, true)

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	assert_true(reloaded.active_grid[0].is_mirrored)
	assert_eq(reloaded.active_grid[0].rotation_quarter_turns, 1)


func test_a_grid_entry_without_a_boolean_for_mirrored_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["mirrored"] = 1

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "mirrored")


func test_the_json_round_trip_of_a_version_1_file_loads_too() -> void:
	var text := FileAccess.get_file_as_string(FIXTURE_PATH)

	var save_data := assert_loaded(read_document(JSON.parse_string(text)))

	assert_eq(save_data.boss_records["warlock"].wins, 2)


func test_a_current_document_survives_the_round_trip_unchanged() -> void:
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


func test_version_26_inserts_the_two_new_talent_ranks() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 25
	document["ability_mastery"] = {
		"fireball": {"total_kills": 15000, "chosen_option_index": [0, 1, 2, 1, 2, 0]}
	}

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(
		upgraded["ability_mastery"]["fireball"]["chosen_option_index"], [0, 1, 2, 1, -1, 2, -1, 0]
	)


func test_an_unknown_version_stays_unchanged_and_is_rejected() -> void:
	var future_document := SaveFixture.rich_document()
	future_document["schema_version"] = 99

	assert_eq(SaveMigration.upgrade(future_document), future_document)
	assert_rejected(read_structure(future_document), ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION, "99")


func test_a_broken_version_1_document_is_still_rejected_by_the_reader() -> void:
	var document := _load_v1_document()
	document["account_stats"] = 5

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "account_stats")

# Version 6 -> 7 (Inventar 2.0): Mengen-Inventar wird zu Stapeln, jeder Spielstand bekommt Taschen

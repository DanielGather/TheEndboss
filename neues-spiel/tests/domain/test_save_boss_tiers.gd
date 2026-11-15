extends SaveReaderTestCase

# Neu (PRD Balancing-Leiter 7.1): Jeder Boss merkt sich seine höchste geschaffte Stufe (Schema 13).
# Ein Sieg hebt sie, eine Niederlage nie; die Migration von Version 12 setzt sie aus den Siegen
# (jeder bisherige Sieg war Stufe 1).


func test_a_victory_raises_the_highest_cleared_tier_and_a_defeat_keeps_it() -> void:
	var record := BossRecord.create_empty()

	record = BossRecord.add_result(record, true, 1000, 1, "0.1.0", 2)
	assert_eq(record.highest_cleared_tier, 2)
	record = BossRecord.add_result(record, false, 1000, 1, "0.1.0", 3)
	assert_eq(record.highest_cleared_tier, 2, "Niederlage")
	record = BossRecord.add_result(record, true, 500, 2, "0.1.0", 1)
	assert_eq(record.highest_cleared_tier, 2, "ein Sieg auf Stufe 1 senkt nicht")
	assert_eq(record.best_time_ms, 500)


func test_the_tier_survives_saving_and_loading_through_json() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(3, 2, 1000, 1, "0.1.0", 2)
	}
	var save_data := SaveFixture.rich_save().with_boss_records(records)

	var loaded := assert_loaded(read_document(SaveFixture.through_json(save_data.to_dict())))

	assert_eq(loaded.boss_records["warlock"].highest_cleared_tier, 2)


func test_a_version_12_document_gets_the_tier_from_its_wins() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 12
	document["boss_records"]["warlock"].erase("highest_cleared_tier")
	document["boss_records"]["deathknight"] = {
		"attempts": 2, "wins": 0, "best_time_ms": -1, "best_time_at_unix": 0, "best_time_build": ""
	}

	var upgraded: Dictionary = SaveMigration.upgrade(document)
	var loaded := assert_loaded(read_document(document))

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(upgraded["boss_records"]["warlock"]["highest_cleared_tier"], 1, "2 Siege")
	assert_eq(upgraded["boss_records"]["deathknight"]["highest_cleared_tier"], 0, "kein Sieg")
	assert_eq(SaveMigration.upgrade(upgraded), upgraded, "idempotent")
	assert_eq(loaded.boss_records["warlock"].highest_cleared_tier, 1)


func test_a_cleared_tier_without_a_win_or_below_zero_is_rejected() -> void:
	for broken_tier: int in [1, -1]:
		var document := SaveFixture.rich_document()
		document["boss_records"]["warlock"] = {
			"attempts": 3,
			"wins": 0,
			"best_time_ms": -1,
			"best_time_at_unix": 0,
			"best_time_build": "",
			"highest_cleared_tier": broken_tier,
		}

		assert_rejected(
			read_structure(document), ErrorCodes.SAVE_INVALID_BOSS_RECORDS, "highest_cleared_tier"
		)

extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (Schema 2): Bestzeit je Boss, Dungeon-Bestwerte und Spielzeit.


func test_a_boss_record_with_a_best_time_is_read() -> void:
	var save_data := assert_loaded(read_structure(SaveFixture.rich_document()))

	var warlock := save_data.boss_records["warlock"]
	assert_eq([warlock.best_time_ms, warlock.best_time_at_unix], [90000, 1])
	assert_eq(warlock.best_time_build, "0.1.0")


func test_a_best_time_without_a_win_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"] = {
		"attempts": 3,
		"wins": 0,
		"best_time_ms": 5000,
		"best_time_at_unix": 1,
		"best_time_build": "0.1.0",
		"highest_cleared_tier": 0,
	}

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_BOSS_RECORDS, "boss_records.warlock"
	)


func test_a_best_time_of_zero_or_below_minus_one_is_rejected() -> void:
	for wrong_time: int in [0, -2]:
		var document := SaveFixture.rich_document()
		document["boss_records"]["warlock"]["best_time_ms"] = wrong_time

		assert_rejected(
			read_structure(document), ErrorCodes.SAVE_INVALID_BOSS_RECORDS, "best_time_ms"
		)


func test_a_win_without_a_measured_time_is_valid() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"]["best_time_ms"] = -1

	var save_data := assert_loaded(read_structure(document))

	assert_false(save_data.boss_records["warlock"].has_best_time())


func test_a_negative_best_time_moment_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"]["best_time_at_unix"] = -1

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_BOSS_RECORDS, "best_time_at_unix"
	)


func test_a_best_time_build_that_is_not_text_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["boss_records"]["warlock"]["best_time_build"] = 5

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "best_time_build")


func test_the_new_account_stats_are_read() -> void:
	var save_data := assert_loaded(read_structure(SaveFixture.rich_document()))

	assert_eq(save_data.account_stats.dungeon_best_survival_ms, 125000)
	assert_eq(save_data.account_stats.dungeon_best_kills, 40)
	assert_eq(save_data.account_stats.play_time_ms, 3600000)


func test_negative_new_account_stats_are_rejected() -> void:
	for stat_key: String in ["dungeon_best_survival_ms", "dungeon_best_kills", "play_time_ms"]:
		var document := SaveFixture.rich_document()
		document["account_stats"][stat_key] = -1

		assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_ACCOUNT_STATS, stat_key)


func test_a_missing_new_account_stat_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"].erase("play_time_ms")

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "play_time_ms")

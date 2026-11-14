extends GameStateTestCase

# Neu, ohne TS-Vorlage (Phase 7d, Beschluss 9): In TheIdle meldet `BossMinigamePanel` das Ergebnis
# eines Kampfes mit `reportBossEncounterResult` an den Server (Tabelle `boss_encounter_results`).
# Lokal bucht `GameState.record_boss_result` Versuch und Sieg in `boss_records`, meldet
# `boss_records_changed` (das Profil hört darauf) und der `SaveService` speichert. Der Boss-Kampf
# ist ein Echtzeit-Lauf: Während er läuft, ändert sich nichts; erst sein Ende bucht das Ergebnis
# (Beschluss 22). Der Schaden des Kampfes kommt über `record_combat_totals`
# (test_game_state_runs.gd).
#
# Erwartete Zahlen aus `SaveFixture.rich_save()`: Warlock 5 Versuche und 2 Siege.

const WARLOCK: String = "warlock"


func _record_of(boss_id: String) -> BossRecord:
	return game_state.save_data.boss_records[boss_id]


# Buchen


func test_a_victory_counts_an_attempt_and_a_win() -> void:
	start_with(SaveData.create_new(game_content))

	var outcome := game_state.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq([_record_of(WARLOCK).attempts, _record_of(WARLOCK).wins], [1, 1])


func test_a_defeat_counts_an_attempt_only() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_boss_result(WARLOCK, false, 60000, 1, "0.1.0")

	assert_eq([_record_of(WARLOCK).attempts, _record_of(WARLOCK).wins], [1, 0])


func test_results_add_up_to_the_counters_of_the_save() -> void:
	start_with(SaveFixture.rich_save())

	game_state.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0")
	game_state.record_boss_result(WARLOCK, false, 60000, 1, "0.1.0")

	assert_eq([_record_of(WARLOCK).attempts, _record_of(WARLOCK).wins], [7, 3])


func test_a_result_changes_no_other_part_of_the_save() -> void:
	var before := SaveFixture.rich_save()
	start_with(before)

	game_state.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0")

	var after := game_state.save_data
	assert_same(after.skills, before.skills)
	assert_same(after.holdings, before.holdings)
	assert_same(after.account_stats, before.account_stats)
	assert_same(after.item_upgrades, before.item_upgrades)
	assert_eq(after.boss_loot_claim_count, before.boss_loot_claim_count)


# Signal und Speichern


func test_a_result_announces_the_boss_records_and_nothing_else() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0")

	assert_signal_emit_count(game_state, "boss_records_changed", 1)
	assert_signal_not_emitted(game_state, "account_stats_changed")
	assert_signal_not_emitted(game_state, "inventory_changed")
	assert_signal_not_emitted(game_state, "grid_changed")
	assert_signal_not_emitted(game_state, "stats_changed")


func test_a_result_is_saved_once_at_the_end_of_the_fight() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_boss_result(WARLOCK, false, 60000, 1, "0.1.0")

	assert_saved_once()
	assert_eq(
		repository.saved_documents[0]["boss_records"],
		{
			WARLOCK:
			{
				"attempts": 1,
				"wins": 0,
				"best_time_ms": -1,
				"best_time_at_unix": 0,
				"best_time_build": "",
				"highest_cleared_tier": 0,
			}
		}
	)


func test_loading_announces_the_boss_records_so_that_a_view_can_fill_itself() -> void:
	watch_signals(game_state)

	game_state.load_game()

	assert_signal_emitted(game_state, "boss_records_changed")


# Ablehnung


func test_an_unknown_boss_is_rejected_without_effect() -> void:
	var before := SaveFixture.rich_save()
	start_with(before)

	var outcome := game_state.record_boss_result("no_such_boss", true, 60000, 1, "0.1.0")

	assert_rejected_without_effect(outcome, ErrorCodes.BOSS_RESULT_UNKNOWN_BOSS, before)
	assert_signal_not_emitted(game_state, "boss_records_changed")


func test_an_empty_boss_id_is_rejected_without_effect() -> void:
	var before := SaveFixture.rich_save()
	start_with(before)

	var outcome := game_state.record_boss_result("", true, 60000, 1, "0.1.0")

	assert_rejected_without_effect(outcome, ErrorCodes.BOSS_RESULT_UNKNOWN_BOSS, before)


func test_without_a_loaded_game_nothing_is_booked() -> void:
	watch_signals(game_state)

	var outcome := game_state.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0")

	assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_null(game_state.save_data)
	assert_not_saved()
	assert_signal_not_emitted(game_state, "boss_records_changed")


# Bestzeit (neu, ohne TS-Vorlage: Vorbereitung der Rangliste)


func test_a_faster_victory_is_saved_as_the_best_time() -> void:
	start_with(SaveFixture.rich_save())

	game_state.record_boss_result(WARLOCK, true, 60000, 5000, "0.2.0")

	assert_eq(_record_of(WARLOCK).best_time_ms, 60000)
	assert_eq(_record_of(WARLOCK).best_time_at_unix, 5000)
	assert_eq(_record_of(WARLOCK).best_time_build, "0.2.0")
	var saved_record: Dictionary = repository.saved_documents[0]["boss_records"][WARLOCK]
	assert_eq(saved_record["best_time_ms"], 60000)


func test_a_slower_victory_and_a_defeat_keep_the_best_time() -> void:
	start_with(SaveFixture.rich_save())

	game_state.record_boss_result(WARLOCK, true, 95000, 5000, "0.2.0")
	game_state.record_boss_result(WARLOCK, false, 1000, 6000, "0.2.0")

	assert_eq(_record_of(WARLOCK).best_time_ms, 90000)
	assert_eq(_record_of(WARLOCK).best_time_build, "0.1.0")


func test_a_win_from_an_old_save_gets_its_first_best_time() -> void:
	start_with(SaveFixture.rich_save())
	game_state.record_boss_result(WARLOCK, true, 95000, 5000, "0.2.0")

	assert_eq(_record_of(WARLOCK).wins, 3)


# Stufen (PRD Balancing-Leiter 7.1)


func test_a_victory_on_a_tier_opens_the_next_one() -> void:
	start_with(SaveData.create_new(game_content))
	assert_eq(game_state.get_highest_unlocked_boss_tier(WARLOCK), 1)

	game_state.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0", 1)
	assert_eq(game_state.get_highest_unlocked_boss_tier(WARLOCK), 2)
	game_state.record_boss_result(WARLOCK, false, 60000, 1, "0.1.0", 2)
	assert_eq(game_state.get_highest_unlocked_boss_tier(WARLOCK), 2, "Niederlage öffnet nichts")
	assert_eq(game_state.get_highest_unlocked_boss_tier("no_such_boss"), 1)


func test_a_tier_the_boss_does_not_have_is_rejected_without_effect() -> void:
	var before := SaveFixture.rich_save()
	start_with(before)

	for tier: int in [0, 5]:
		var outcome := game_state.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0", tier)

		assert_rejected_without_effect(outcome, ErrorCodes.BOSS_RESULT_INVALID_TIER, before)

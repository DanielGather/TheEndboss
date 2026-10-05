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

	var outcome := game_state.record_boss_result(WARLOCK, true)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq([_record_of(WARLOCK).attempts, _record_of(WARLOCK).wins], [1, 1])


func test_a_defeat_counts_an_attempt_only() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_boss_result(WARLOCK, false)

	assert_eq([_record_of(WARLOCK).attempts, _record_of(WARLOCK).wins], [1, 0])


func test_results_add_up_to_the_counters_of_the_save() -> void:
	start_with(SaveFixture.rich_save())

	game_state.record_boss_result(WARLOCK, true)
	game_state.record_boss_result(WARLOCK, false)

	assert_eq([_record_of(WARLOCK).attempts, _record_of(WARLOCK).wins], [7, 3])


func test_a_result_changes_no_other_part_of_the_save() -> void:
	var before := SaveFixture.rich_save()
	start_with(before)

	game_state.record_boss_result(WARLOCK, true)

	var after := game_state.save_data
	assert_same(after.skills, before.skills)
	assert_same(after.inventory, before.inventory)
	assert_same(after.active_grid, before.active_grid)
	assert_same(after.storage_grid, before.storage_grid)
	assert_same(after.account_stats, before.account_stats)
	assert_same(after.item_upgrades, before.item_upgrades)
	assert_eq(after.boss_loot_claim_count, before.boss_loot_claim_count)


# Signal und Speichern


func test_a_result_announces_the_boss_records_and_nothing_else() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_boss_result(WARLOCK, true)

	assert_signal_emit_count(game_state, "boss_records_changed", 1)
	assert_signal_not_emitted(game_state, "account_stats_changed")
	assert_signal_not_emitted(game_state, "inventory_changed")
	assert_signal_not_emitted(game_state, "grid_changed")
	assert_signal_not_emitted(game_state, "stats_changed")


func test_a_result_is_saved_once_at_the_end_of_the_fight() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_boss_result(WARLOCK, false)

	assert_saved_once()
	assert_eq(repository.saved_documents[0]["boss_records"], {WARLOCK: {"attempts": 1, "wins": 0}})


func test_loading_announces_the_boss_records_so_that_a_view_can_fill_itself() -> void:
	watch_signals(game_state)

	game_state.load_game()

	assert_signal_emitted(game_state, "boss_records_changed")


# Ablehnung


func test_an_unknown_boss_is_rejected_without_effect() -> void:
	var before := SaveFixture.rich_save()
	start_with(before)

	var outcome := game_state.record_boss_result("no_such_boss", true)

	assert_rejected_without_effect(outcome, ErrorCodes.BOSS_RESULT_UNKNOWN_BOSS, before)
	assert_signal_not_emitted(game_state, "boss_records_changed")


func test_an_empty_boss_id_is_rejected_without_effect() -> void:
	var before := SaveFixture.rich_save()
	start_with(before)

	var outcome := game_state.record_boss_result("", true)

	assert_rejected_without_effect(outcome, ErrorCodes.BOSS_RESULT_UNKNOWN_BOSS, before)


func test_without_a_loaded_game_nothing_is_booked() -> void:
	watch_signals(game_state)

	var outcome := game_state.record_boss_result(WARLOCK, true)

	assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_null(game_state.save_data)
	assert_not_saved()
	assert_signal_not_emitted(game_state, "boss_records_changed")

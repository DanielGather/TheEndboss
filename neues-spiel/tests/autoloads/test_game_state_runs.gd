extends GameStateTestCase

# Neu, ohne TS-Vorlage: `recordCombatTotals`, `collectDungeonLoot` und `resetProgress` des
# `gameStore.ts`. Ein Dungeon-Lauf und ein Boss-Kampf sind Echtzeit-Läufe (Phase 7 und 8), die am
# Ende ein Ergebnis melden; nur das ändert den Spielstand, und der `SaveService` speichert dann (bei
# Lauf- oder Kampfende, Beschluss 22). Dazu: Fortschritt zurücksetzen (Profil) und ein gescheitertes
# Speichern, das das Spiel nicht anhält.

# Kampf-Ergebnis


func test_a_combat_run_adds_its_damage_and_kills_to_the_all_time_counters() -> void:
	start_with(SaveData.create_new(game_content))

	var outcome := game_state.record_combat_totals(CombatRunTotals.create(250.5, 12))

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.account_stats.total_damage_dealt, 250.5)
	assert_eq(game_state.save_data.account_stats.dungeon_kill_count, 12)
	assert_eq(game_state.save_data.account_stats.equipment_crafted_count, 0)


func test_two_runs_add_up() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(CombatRunTotals.create(100.0, 5))
	game_state.record_combat_totals(CombatRunTotals.create(50.25, 0))

	assert_eq(game_state.save_data.account_stats.total_damage_dealt, 150.25)
	assert_eq(game_state.save_data.account_stats.dungeon_kill_count, 5)


func test_a_combat_run_announces_the_account_stats_and_saves_at_the_end_of_the_run() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(CombatRunTotals.create(10.0, 1))

	assert_signal_emit_count(game_state, "account_stats_changed", 1)
	assert_signal_not_emitted(game_state, "inventory_changed")
	assert_signal_not_emitted(game_state, "stats_changed")
	assert_saved_once()


func test_a_run_without_damage_still_saves() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.record_combat_totals(CombatRunTotals.create(0.0, 0))

	assert_saved_once()


# Dungeon-Beute


func test_dungeon_loot_is_booked_into_the_inventory() -> void:
	start_with(character_with_inventory({"ingot_copper": 2}))

	var outcome := game_state.collect_dungeon_loot({"raw_ore_copper": 3, "ingot_copper": 1})

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(
		SaveFixture.material_quantities(game_state.save_data.holdings, game_content),
		{"ingot_copper": 3, "raw_ore_copper": 3}
	)


func test_dungeon_loot_announces_the_inventory_and_saves_at_the_end_of_the_run() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.collect_dungeon_loot({"raw_ore_copper": 3})

	assert_signal_emit_count(game_state, "inventory_changed", 1)
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_saved_once()


func test_a_run_without_loot_changes_nothing_and_saves_nothing() -> void:
	start_with(SaveData.create_new(game_content))
	var state_before := game_state.save_data

	var outcome := game_state.collect_dungeon_loot({"raw_ore_copper": 0})

	assert_true(outcome.is_ok)
	assert_same(game_state.save_data, state_before)
	assert_not_saved()
	assert_signal_not_emitted(game_state, "inventory_changed")


func test_an_empty_loot_changes_nothing_and_saves_nothing() -> void:
	start_with(SaveData.create_new(game_content))

	var outcome := game_state.collect_dungeon_loot({})

	assert_true(outcome.is_ok)
	assert_not_saved()


func test_an_unknown_item_in_the_loot_is_logged_and_skipped() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.collect_dungeon_loot({"does_not_exist": 4, "raw_ore_copper": 1})

	assert_eq(
		SaveFixture.material_quantities(game_state.save_data.holdings, game_content),
		{"raw_ore_copper": 1}
	)
	assert_push_error('"does_not_exist"')


# Fortschritt zurücksetzen


func test_resetting_the_progress_begins_a_new_character() -> void:
	var progressed := (
		SaveFixture
		. with_only_materials(SaveFixture.rich_save(), {"ingot_copper": 40}, game_content)
		. with_boss_loot_claim_count(3)
	)
	start_with(progressed)

	var outcome := game_state.reset_progress()

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.to_dict(), SaveData.create_new(game_content).to_dict())


func test_resetting_announces_everything_clears_the_events_and_saves() -> void:
	start_with(character_with_inventory({"raw_ore_copper": 10}))
	game_state.craft_smelting_recipe("smelt_ingot_copper")
	assert_eq(game_state.events.size(), 1)
	repository.saved_documents.clear()

	game_state.reset_progress()

	assert_eq(game_state.events.size(), 0)
	assert_signal_emitted(game_state, "stats_changed")
	assert_signal_emitted(game_state, "grid_changed")
	assert_signal_emitted(game_state, "inventory_changed")
	assert_signal_emitted(game_state, "item_upgrades_changed")
	assert_signal_emitted(game_state, "account_stats_changed")
	assert_saved_once()


func test_the_state_after_a_reset_is_what_the_next_load_would_give() -> void:
	start_with(SaveFixture.rich_save())

	game_state.reset_progress()

	assert_eq(repository.saved_documents[0], SaveData.create_new(game_content).to_dict())


# Neustart mit Aufzeichnungen


func test_a_restart_begins_a_new_character_and_keeps_only_the_statistics() -> void:
	var progressed := SaveFixture.with_only_materials(
		SaveFixture.rich_save(), {"ingot_copper": 40}, game_content
	)
	start_with(progressed)

	var outcome := game_state.restart_keeping_records()

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	var expected := (
		SaveData
		. create_new(game_content)
		. with_account_stats(progressed.account_stats)
		. with_boss_records(BossRecord.without_cleared_tiers(progressed.boss_records))
	)
	assert_eq(game_state.save_data.to_dict(), expected.to_dict())
	assert_gt(game_state.save_data.account_stats.total_damage_dealt, 0.0)
	assert_gt(game_state.save_data.boss_records.size(), 0)
	for boss_id in progressed.boss_records:
		var kept := game_state.save_data.boss_records[boss_id]
		assert_eq(kept.wins, progressed.boss_records[boss_id].wins, boss_id)
		assert_eq(kept.best_time_ms, progressed.boss_records[boss_id].best_time_ms, boss_id)
		assert_eq(kept.highest_cleared_tier, 0, boss_id)
		assert_eq(game_state.get_highest_unlocked_boss_tier(boss_id), 1, boss_id)
	assert_eq(game_state.get_meta_progression().total_kill_count, 0)
	assert_eq(game_state.get_meta_progression().found_item_ids.size(), 0)


func test_a_restarted_save_loads_again_with_victories_but_no_cleared_tier() -> void:
	start_with(SaveFixture.rich_save())
	game_state.restart_keeping_records()

	var loaded := SaveData.from_dict(
		SaveFixture.through_json(game_state.save_data.to_dict()), game_content
	)

	assert_true(loaded.is_ok, "%s: %s" % [loaded.code, loaded.message])
	var records := (loaded as LoadedSave).save_data.boss_records
	assert_gt(records.size(), 0)
	for boss_id in records:
		assert_eq(records[boss_id].highest_cleared_tier, 0, boss_id)
		assert_eq(records[boss_id].wins, game_state.save_data.boss_records[boss_id].wins, boss_id)


func test_a_restart_announces_everything_and_saves_once() -> void:
	start_with(SaveFixture.rich_save())

	game_state.restart_keeping_records()

	assert_signal_emitted(game_state, "inventory_changed")
	assert_signal_emitted(game_state, "grid_changed")
	assert_signal_emitted(game_state, "account_stats_changed")
	assert_saved_once()


func test_a_restart_without_a_game_fails() -> void:
	var outcome := game_state.restart_keeping_records()

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)


# Gescheitertes Speichern


func test_a_failed_save_is_logged_with_the_code_and_the_game_stays_playable() -> void:
	start_with(character_with_inventory({"raw_ore_copper": 20}))
	repository.save_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "Platte voll")

	var first := game_state.craft_smelting_recipe("smelt_ingot_copper")
	var second := game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_true(first.is_ok, "die Aktion selbst gelingt")
	assert_true(second.is_ok)
	assert_eq(game_state.save_data.holdings.count_of("ingot_copper"), 2)
	assert_push_error("SAVE_WRITE_FAILED")
	assert_push_error("SAVE_WRITE_FAILED")


func test_the_log_of_a_failed_save_names_the_code_but_never_the_save_content() -> void:
	start_with(character_with_inventory({"raw_ore_copper": 20}))
	repository.save_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "Platte voll")

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	var logged_errors := get_errors()
	assert_eq(logged_errors.size(), 1)
	var logged_error: Variant = logged_errors[0]
	assert_true(logged_error.contains_text("SAVE_WRITE_FAILED"))
	assert_true(logged_error.contains_text("Platte voll"))
	assert_false(logged_error.contains_text("raw_ore_copper"), "keine Spielstandinhalte im Log")
	assert_false(logged_error.contains_text("ingot_copper"))
	logged_error.handled = true


func test_after_a_failed_save_the_next_successful_one_writes_the_newest_state() -> void:
	start_with(character_with_inventory({"raw_ore_copper": 20}))
	repository.save_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "Platte voll")
	game_state.craft_smelting_recipe("smelt_ingot_copper")
	assert_push_error("SAVE_WRITE_FAILED")
	repository.save_outcome = null
	repository.saved_documents.clear()

	game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_saved_once()
	var saved_ingots := 0
	for storage_entry: Dictionary in repository.saved_documents[0]["storage_grid"]:
		if storage_entry["item_id"] == "ingot_copper":
			saved_ingots += storage_entry["count"]
	assert_eq(saved_ingots, 2, "beide Herstellungen stehen im gespeicherten Lager")

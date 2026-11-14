extends ArenaEncounterTestCase

# Portiert aus `BossMinigamePanel.handleEncounterEnd` und `BossArenaScreen` (Phase `result`) in
# TheIdle: Am Ende des Kampfes (nicht früher, auch nicht bei Absturz) wird das Ergebnis gebucht und
# der Ergebnis-Bildschirm gezeigt. Gebucht wird mit `GameState.record_combat_totals` (der Schaden
# des Kampfes, auch bei einer Niederlage) und `GameState.record_boss_result` (Versuch, bei einem
# Sieg auch Sieg); der `SaveService` speichert nach jeder der beiden Aktionen. Nach einem Sieg zieht
# die Arena das Angebot der Beute (`BossLootOffer.roll` mit ihrem Generator) und gibt es dem
# Bildschirm. Wiederholen und Zurück meldet der Bildschirm; die Arena reicht sie als
# `restart_requested` und `exit_requested` nach oben. Die Referenz hat dazu keinen Test, alle Tests
# sind neu.
#
# Zahlen: Basis-Angriffsschaden 1 (Seed 14, kein Krit), ein Boss mit 1 Leben stirbt am ersten
# Treffer (Treffer rund 36 Frames nach dem Schuss), 1200 ms Wartezeit sind 75 Frames nach der
# Entscheidung. Der Generator der Beute hat den Seed 3.


func _record() -> BossRecord:
	return GameState.save_data.boss_records[WARLOCK]


# Während des Kampfes wird nichts gebucht


func test_nothing_is_booked_or_saved_while_the_fight_runs() -> void:
	var arena := build_arena_with_boss()
	var state_before := GameState.save_data

	hit_the_boss_once(arena)
	run_frames(arena, 10, AIM)

	assert_gt(arena.get_damage_dealt(), 0.0, "es wurde Schaden verursacht")
	assert_same(GameState.save_data, state_before, "der Spielstand bleibt, wie er war")
	assert_eq(repository.saved_documents.size(), 0)


func test_nothing_is_booked_between_the_decision_and_the_result() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	run_frames(arena, 1, AIM)

	run_frames(arena, 74, AIM)

	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.DEFEAT)
	assert_eq(repository.saved_documents.size(), 0)
	assert_false(GameState.save_data.boss_records.has(WARLOCK))


# Das Ergebnis wird gebucht


func test_a_defeat_books_its_damage_and_an_attempt_without_a_win() -> void:
	var arena := build_arena_with_boss()
	hit_the_boss_once(arena)

	lose_and_wait(arena)

	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 1.0)
	assert_eq(
		GameState.save_data.account_stats.dungeon_kill_count, 0, "ein Boss-Kampf hat keine Kills"
	)
	assert_eq([_record().attempts, _record().wins], [1, 0])


func test_a_victory_books_its_damage_an_attempt_and_a_win() -> void:
	var arena := arena_with_a_weak_boss()

	fight_until_the_result(arena)

	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.VICTORY)
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 1.0)
	assert_eq([_record().attempts, _record().wins], [1, 1])


func test_a_victory_counts_the_boss_as_a_fireball_kill_for_the_talent_tree() -> void:
	var arena := arena_with_a_weak_boss()

	fight_until_the_result(arena)

	assert_eq(GameState.get_mastery_progress(AbilityHit.SOURCE_FIREBALL).total_kills, 1)


func test_a_defeat_counts_no_fireball_kill() -> void:
	var arena := build_arena_with_boss()
	hit_the_boss_once(arena)

	lose_and_wait(arena)

	assert_eq(GameState.get_mastery_progress(AbilityHit.SOURCE_FIREBALL).total_kills, 0)


func test_the_damage_booked_is_the_whole_damage_of_the_fight() -> void:
	var arena := build_arena_with_boss()
	hit_the_boss_once(arena)
	hit_the_boss_once(arena)
	var damage_of_the_fight := arena.get_damage_dealt()

	lose_and_wait(arena)

	assert_gte(damage_of_the_fight, 2.0)
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, damage_of_the_fight)


func test_the_damage_adds_to_what_was_there_before() -> void:
	GameState.record_combat_totals(CombatRunTotals.create(100.0, 3))
	var arena := build_arena_with_boss()
	hit_the_boss_once(arena)

	lose_and_wait(arena)

	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 101.0)
	assert_eq(GameState.save_data.account_stats.dungeon_kill_count, 3)


func test_the_attempt_adds_to_the_earlier_results() -> void:
	GameState.record_boss_result(WARLOCK, true, 60000, 1, "0.1.0")
	var arena := build_arena_with_boss()

	lose_and_wait(arena)

	assert_eq([_record().attempts, _record().wins], [2, 1])


func test_the_result_is_saved_after_both_bookings() -> void:
	var arena := build_arena_with_boss()
	repository.saved_documents.clear()

	lose_and_wait(arena)

	assert_eq(repository.saved_documents.size(), 2, "je Aktion ein Speichern")
	assert_eq(repository.saved_documents[1], GameState.save_data.to_dict())
	assert_eq(
		repository.saved_documents[1]["boss_records"],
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


func test_the_result_is_booked_exactly_once() -> void:
	var arena := build_arena_with_boss()
	lose_and_wait(arena)
	var saves_after_the_result := repository.saved_documents.size()

	run_frames(arena, 300, AIM)

	assert_eq(_record().attempts, 1)
	assert_eq(repository.saved_documents.size(), saves_after_the_result)


func test_leaving_the_arena_in_the_wait_loses_the_fight_and_books_nothing() -> void:
	# Esc während der Wartezeit: Der Kampf war entschieden, ist aber noch nicht gebucht. Wie bei
	# einem Absturz geht nur dieser Kampf verloren.
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	run_frames(arena, 30, AIM)

	remove_child(arena)
	arena.free()

	assert_eq(repository.saved_documents.size(), 0)
	assert_false(GameState.save_data.boss_records.has(WARLOCK))


# Fehler beim Buchen werden gemeldet, nicht verschluckt


func test_a_boss_that_is_unknown_to_the_game_is_logged_but_the_damage_is_booked() -> void:
	var config := encounter_config_with_victory_delay(1200)
	config.boss_id = "no_such_boss"
	encounter_config_override = config
	var arena := build_arena_with_boss()
	hit_the_boss_once(arena)

	lose_and_wait(arena)

	assert_push_error("BOSS_RESULT_UNKNOWN_BOSS")
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 1.0)
	assert_eq(GameState.save_data.boss_records.size(), 0)


func test_a_victory_over_a_boss_without_loot_shows_the_screen_without_a_choice() -> void:
	# Eine ID ohne Beutetabelle: Es gibt nichts zu wählen (und das Buchen lehnt den Boss ab).
	var config := encounter_config_with_victory_delay(1200)
	config.boss_id = "no_such_boss"
	encounter_config_override = config
	var arena := arena_with_a_weak_boss()

	fight_until_the_result(arena)

	assert_push_error("BOSS_RESULT_UNKNOWN_BOSS")
	assert_true(result_screen_of(arena).visible)
	assert_eq((result_screen_of(arena).get_node("%Panel") as TitledPanel).title, "Sieg!")
	assert_null(result_screen_of(arena).get_offer())
	assert_false((result_screen_of(arena).get_node("%LootChoice") as Control).visible)


func test_without_a_loaded_game_both_bookings_fail_and_are_logged_with_their_code() -> void:
	var arena := build_arena_with_boss()
	GameState.setup(game_content, SaveService)

	lose_and_wait(arena)

	assert_push_error("GAME_STATE_NOT_LOADED")
	assert_push_error("GAME_STATE_NOT_LOADED")
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RESULT, "der Bildschirm kommt")


# Bestzeit und Spielzeit (neu, ohne TS-Vorlage: Vorbereitung der Rangliste)


func test_a_victory_books_the_fight_time_as_best_time_and_play_time() -> void:
	var arena := arena_with_a_weak_boss()

	fight_until_the_result(arena)

	var fight_time_ms := arena.get_encounter().get_fight_time_ms()
	assert_gt(fight_time_ms, 0)
	assert_eq(_record().best_time_ms, fight_time_ms)
	assert_gt(_record().best_time_at_unix, 0, "der Zeitpunkt des Sieges")
	assert_eq(_record().best_time_build, BuildInfoAdapter.get_version())
	assert_eq(GameState.save_data.account_stats.play_time_ms, fight_time_ms)


func test_a_defeat_books_the_play_time_but_no_best_time() -> void:
	var arena := build_arena_with_boss()
	run_frames(arena, 10, AIM)

	lose_and_wait(arena)

	assert_gt(GameState.save_data.account_stats.play_time_ms, 0)
	assert_eq(_record().best_time_ms, -1)


func test_the_aftermath_does_not_count_as_fight_time() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)
	run_frames(arena, 1, AIM)
	var fight_time_at_decision := arena.get_encounter().get_fight_time_ms()

	run_frames(arena, 74, AIM)

	assert_eq(arena.get_encounter().get_fight_time_ms(), fight_time_at_decision)

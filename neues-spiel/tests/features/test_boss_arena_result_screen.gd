extends ArenaEncounterTestCase

# Neu, ohne TS-Vorlage: Der Ergebnis-Bildschirm in der Arena (`BossArenaScreen.tsx`, Phase `result`
# in TheIdle): Nach einer Niederlage "Niederlage" mit "Versuch es erneut.", nach einem Sieg "Sieg!"
# mit der Beute-Auswahl (das Angebot zieht die Arena mit ihrem Generator, Seed 3: Handschuhe und
# Stiefel). Wiederholen und Zurück meldet der Bildschirm, die Arena reicht sie als
# `restart_requested` und `exit_requested` nach oben. Gebucht wird in test_boss_arena_result.gd,
# der Bildschirm selbst (Abholen, Meldungen) in test_boss_result_screen*.gd.
#
# Seed 3 (von Hand mit `BossLoot.roll_boss_loot_offer` gelesen): erster Wurf Handschuhe (4 Zellen),
# zweiter Stiefel (2 Zellen). Beide passen nicht in die eine freie Zelle des vollen Lagers.

# Der Ergebnis-Bildschirm


func test_the_screen_is_hidden_while_the_fight_runs_and_in_the_wait() -> void:
	var arena := build_arena_with_boss()
	assert_false(result_screen_of(arena).visible)

	kill_the_player(arena)
	run_frames(arena, 70, AIM)

	assert_false(result_screen_of(arena).visible, "noch in der Wartezeit")


func test_a_defeat_shows_the_defeat_screen_when_the_result_is_there() -> void:
	var arena := build_arena_with_boss()

	lose_and_wait(arena)

	assert_true(result_screen_of(arena).visible)
	assert_eq((result_screen_of(arena).get_node("%Panel") as TitledPanel).title, "Niederlage")
	assert_false((result_screen_of(arena).get_node("%LootChoice") as Control).visible)
	assert_null(result_screen_of(arena).get_offer())


func test_a_victory_shows_the_victory_screen_with_the_offer_of_the_loot() -> void:
	var arena := arena_with_a_weak_boss()

	fight_until_the_result(arena)

	assert_true(result_screen_of(arena).visible)
	assert_eq((result_screen_of(arena).get_node("%Panel") as TitledPanel).title, "Sieg!")
	var expected_offer := BossLoot.roll_boss_loot_offer(
		game_content.get_boss_loot_table(WARLOCK), seeded(3)
	)
	assert_eq(result_screen_of(arena).get_offer().offered_item_ids, expected_offer)
	assert_eq(result_screen_of(arena).get_offer().get_phase(), BossLootOffer.Phase.CHOOSING)


func test_the_loot_choice_of_the_screen_claims_into_the_storage_of_the_game() -> void:
	var arena := arena_with_a_weak_boss()
	fight_until_the_result(arena)
	var offered := result_screen_of(arena).get_offer().offered_item_ids
	var choice := result_screen_of(arena).get_node("%LootChoice") as BossLootChoice
	var first_card := choice.get_node("%Cards").get_child(0) as BossLootCard

	(first_card.get_node("%ChooseButton") as Button).pressed.emit()

	assert_eq(GameState.save_data.storage_grid[-1].item_id, offered[0])
	assert_eq(GameState.save_data.storage_grid[-1].instance_id, "boss-loot-0")
	assert_eq(result_screen_of(arena).get_offer().get_phase(), BossLootOffer.Phase.CLAIMED)


func test_a_full_storage_keeps_the_choice_open_in_the_arena() -> void:
	start_game_with_the_storage_full()
	var arena := arena_with_a_weak_boss()
	fight_until_the_result(arena)
	var choice := result_screen_of(arena).get_node("%LootChoice") as BossLootChoice
	var first_card := choice.get_node("%Cards").get_child(0) as BossLootCard

	(first_card.get_node("%ChooseButton") as Button).pressed.emit()

	assert_eq(result_screen_of(arena).get_offer().get_phase(), BossLootOffer.Phase.FAILED)
	assert_eq(
		(choice.get_node("%ErrorLabel") as Label).text,
		"Im Lager ist kein Platz mehr für dieses Item."
	)
	assert_eq(choice.get_node("%Cards").get_child_count(), 2, "beide stehen weiter zur Wahl")


func test_the_retry_button_asks_for_a_new_arena() -> void:
	var arena := build_arena_with_boss()
	lose_and_wait(arena)
	watch_signals(arena)

	(result_screen_of(arena).get_node("%RetryButton") as Button).pressed.emit()

	assert_signal_emit_count(arena, "restart_requested", 1)
	assert_signal_not_emitted(arena, "exit_requested")


func test_the_back_button_closes_the_arena() -> void:
	var arena := build_arena_with_boss()
	lose_and_wait(arena)
	watch_signals(arena)

	(result_screen_of(arena).get_node("%BackButton") as Button).pressed.emit()

	assert_signal_emit_count(arena, "exit_requested", 1)
	assert_signal_not_emitted(arena, "restart_requested")


func test_the_screen_lies_above_the_arena_in_its_own_layer() -> void:
	# Die Kamera zoomt alles der Standard-Ebene mit; der Bildschirm gehört in eine `CanvasLayer`.
	var arena := build_arena_with_boss()

	var layer := result_screen_of(arena).get_parent() as CanvasLayer

	assert_not_null(layer)
	assert_gt(layer.layer, 0)


# Esc


func test_escape_leaves_the_arena_from_the_result_screen_too() -> void:
	var arena := build_arena_with_boss()
	lose_and_wait(arena)
	watch_signals(arena)
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true

	arena._unhandled_input(escape)

	assert_signal_emit_count(arena, "exit_requested", 1)


func test_a_victory_shows_the_boss_as_a_fireball_kill_and_a_wish_for_the_talents_goes_up() -> void:
	var arena := arena_with_a_weak_boss()
	watch_signals(arena)

	fight_until_the_result(arena)

	var row := result_screen_of(arena).get_node("%MasteryRow") as MasteryResultRow
	assert_true(row.visible)
	assert_eq((row.get_node("%KillsLabel") as Label).text, "Feuerball-Kills: +1 (gesamt 1)")
	row.talents_requested.emit()
	assert_signal_emitted_with_parameters(
		arena, "feature_requested", [FeatureFlags.Feature.TALENTS]
	)


func test_a_victory_that_brings_a_level_up_shows_it_and_a_wish_for_the_passive_tree_goes_up(
) -> void:
	# Echter Inhalt: Level 2 ab 20 EP, 1 EP je Kill; der Boss zählt als Kill.
	start_game_with(
		SaveData.create_new(game_content).with_meta_progression(MetaProgressionState.create(19))
	)
	var arena := arena_with_a_weak_boss()
	watch_signals(arena)

	fight_until_the_result(arena)

	assert_eq(GameState.get_character_level().level, 2)
	var row := result_screen_of(arena).get_node("%LevelUpRow") as LevelUpResultRow
	assert_true(row.visible)
	assert_eq(
		(row.get_node("%LevelUpMessageLabel") as Label).text, "Level-up! Level 2 - freie Punkte: 1"
	)
	row.passive_tree_requested.emit()
	assert_signal_emitted_with_parameters(
		arena, "feature_requested", [FeatureFlags.Feature.PASSIVE_TREE]
	)

extends UiStateTestCase

# PRD_Beute_Fortschrittskette 13: Das Ergebnisfenster des Kampfes, der einen Dungeon freischaltet,
# sagt „Neuer Dungeon freigeschaltet: …“, nur beim ersten Mal. Geprüft mit dem Dummy-Dungeon (den
# der Warlock freischaltet) und mit einem gesperrten Dungeon in der Auswahl.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")


func before_each() -> void:
	super.before_each()
	# Mit Stab und Fertigkeits-Rune: Ohne sie ist jeder Start gesperrt.
	start_game_with(SaveFixture.with_staff(SaveData.create_new(game_content), game_content))
	game_content.dungeon.dev_config.show_dummy_dungeon = true


func after_each() -> void:
	game_content.dungeon.dev_config.show_dummy_dungeon = false
	super.after_each()


func _win_against_the_warlock() -> CombatRunReports:
	return BossRunBooking.book("warlock", true, 100.0, 60000, 1, 1)


func test_the_first_victory_over_the_warlock_announces_the_dummy_dungeon() -> void:
	var reports := _win_against_the_warlock()

	# Der Warlock schaltet den Friedhof (PRD_Dungeon2_Friedhof) und den Dummy frei; seit PRD
	# Kettenblitz/Pulsschlag Etappe 5 gibt der erste Sieg auch die Fertigkeits-Rune Kettenblitz.
	assert_eq(
		reports.unlock_hint,
		(
			"Neuer Dungeon freigeschaltet: Friedhof\n"
			+ "Neuer Dungeon freigeschaltet: Dummy-Dungeon (Debug)\n"
			+ game_content.runes.ui.skill_rune_granted_format.format({"name": "Kettenblitz"})
		)
	)
	assert_eq(GameState.save_data.holdings.count_of("skill_rune_chain_lightning"), 1)


func test_a_second_victory_or_a_defeat_announces_nothing() -> void:
	assert_eq(BossRunBooking.book("warlock", false, 10.0, 1000, 0, 1).unlock_hint, "")
	_win_against_the_warlock()

	assert_eq(_win_against_the_warlock().unlock_hint, "")


func test_the_selection_shows_the_locked_dummy_with_its_boss() -> void:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonPanel

	var tiles := panel.get_tiles()

	assert_eq(tiles.size(), 3, "Krypta, Friedhof, Dummy")
	var dummy_tile := tiles[2]
	assert_eq(dummy_tile.get_record_text(), "🔒 Gesperrt – freischalten: Warlock besiegen")
	assert_true(dummy_tile.is_locked, "gesperrt: öffnet kein Fenster")


func test_after_the_victory_the_dummy_is_free() -> void:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonPanel

	_win_against_the_warlock()

	var dummy_tile := panel.get_tiles()[2]
	assert_false(dummy_tile.is_locked)
	dummy_tile.activated.emit()
	assert_false(panel.get_detail_window().get_bar().get_enter_button().disabled)

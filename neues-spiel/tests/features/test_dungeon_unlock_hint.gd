extends UiStateTestCase

# PRD_Beute_Fortschrittskette 13: Das Ergebnisfenster des Kampfes, der einen Dungeon freischaltet,
# sagt „Neuer Dungeon freigeschaltet: …“, nur beim ersten Mal. Geprüft mit dem Dummy-Dungeon (den
# der Warlock freischaltet) und mit einem gesperrten Dungeon in der Auswahl.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")


func before_each() -> void:
	super.before_each()
	start_game_with(SaveData.create_new(game_content))
	game_content.dungeon.dev_config.show_dummy_dungeon = true


func after_each() -> void:
	game_content.dungeon.dev_config.show_dummy_dungeon = false
	super.after_each()


func _win_against_the_warlock() -> CombatRunReports:
	return BossRunBooking.book("warlock", true, 100.0, 60000, 1, 1)


func test_the_first_victory_over_the_warlock_announces_the_dummy_dungeon() -> void:
	var reports := _win_against_the_warlock()

	assert_eq(reports.unlock_hint, "Neuer Dungeon freigeschaltet: Dummy-Dungeon (Debug)")


func test_a_second_victory_or_a_defeat_announces_nothing() -> void:
	assert_eq(BossRunBooking.book("warlock", false, 10.0, 1000, 0, 1).unlock_hint, "")
	_win_against_the_warlock()

	assert_eq(_win_against_the_warlock().unlock_hint, "")


func test_the_selection_shows_the_locked_dummy_with_its_boss() -> void:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonPanel

	var bars := panel.get_bars()

	assert_eq(bars.size(), 2)
	var dummy_bar := bars[1]
	assert_eq(
		(dummy_bar.get_node("%StatusLabel") as Label).text,
		"Gesperrt – freischalten: Warlock besiegen"
	)
	assert_false(dummy_bar.get_info_button().visible, "gesperrt: keine Info-Box")


func test_after_the_victory_the_dummy_is_free() -> void:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonPanel

	_win_against_the_warlock()

	var dummy_bar := panel.get_bars()[1]
	assert_true(dummy_bar.get_info_button().visible)
	assert_false((dummy_bar.get_node("%EnterButton") as Button).disabled)

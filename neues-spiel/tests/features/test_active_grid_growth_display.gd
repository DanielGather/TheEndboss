extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Gold 3.4b, Etappe 6): Ziel unter dem aktiven Raster, Wachsen nach dem
# Sieg und der Hinweis im Ergebnis des Kampfs.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")


func _start() -> void:
	start_game_with(new_character_with_inventory({}))
	GameState.record_boss_result("warlock", true, 1000, 1, "0.1.0", 1)
	GameState.record_boss_result("deathknight", true, 1000, 1, "0.1.0", 1)


func test_the_last_boss_grows_the_grid_and_says_so() -> void:
	_start()
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	var goal_label := grids.get_node("%ActiveGrowthLabel") as Label
	var occupancy := grids.get_node("%ActiveOccupancyLabel") as Label
	assert_eq(goal_label.text, "Bosse besiegt (auch ohne Bedingung): 2 / 3 (dann +1 Zeile)")
	assert_string_contains(occupancy.text, "/ 48 Felder")
	watch_signals(GameState)

	var reports := BossRunBooking.book("soul_shepherd", true, 1.0, 1000, 0, 1)

	assert_string_contains(reports.unlock_hint, "Aktives Raster vergrößert: 8 × 7 Felder!")
	assert_eq(goal_label.text, "Bosse besiegt (ab 3 Bedingungen): 0 / 3 (dann +1 Zeile)")
	assert_string_contains(occupancy.text, "/ 56 Felder")
	assert_signal_emitted(GameState, "grid_changed")
	assert_signal_emitted(GameState, "stats_changed")


func test_a_second_victory_gives_no_hint() -> void:
	_start()
	GameState.record_boss_result("soul_shepherd", true, 1000, 1, "0.1.0", 1)

	var reports := BossRunBooking.book("soul_shepherd", true, 1.0, 1000, 0, 1)

	assert_false("Raster" in reports.unlock_hint)

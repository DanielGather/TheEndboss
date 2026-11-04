extends ItemGridBoardTestCase

# Portiert aus `GridBoard` in GridBoard.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür):
# Ein Raster zeichnet seine Zellen und hat ein `GridItemView` je Item seines Rasters; der Rahmen des
# aktiven Rasters ist grün (dessen Werte zählen). Das Raster ist ein Panel (PATTERNS 21): Es liest
# den `GameState` in `refresh()` (einmal in `_ready()` und bei jedem Signal) und hält keinen
# Spielzustand, nur den der Oberfläche (welches Item gewählt ist). Die Wahl kommt vom Rechtsklick
# auf ein Item (Beschluss 39) und wird nach oben gemeldet. Vorschau und Ablegen stehen in
# test_item_grid_board_preview.gd und test_item_grid_board_drop.gd.
#
# Erwartete Werte (aus der Config, von Hand): aktives Raster 4 x 6, Lager 12 x 12, Zelle 44 px,
# Rahmen 2 px; also 4 * 44 + 2 * 2 = 180 mal 6 * 44 + 2 * 2 = 268 und 12 * 44 + 4 = 532. Den
# Standard-Spielstand beschreibt `ItemGridBoardTestCase`.

# Größe und Rahmen


func test_the_active_grid_is_as_large_as_its_cells_and_frame() -> void:
	start_with_standard_save()

	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(board.custom_minimum_size, Vector2(8 * CELL + 2 * BORDER, 6 * CELL + 2 * BORDER))


func test_the_storage_is_as_large_as_its_cells_and_frame() -> void:
	start_with_standard_save()

	var board := build_board(GridLayouts.GridName.STORAGE)

	assert_eq(board.custom_minimum_size, Vector2(12 * CELL + 2 * BORDER, 12 * CELL + 2 * BORDER))


func test_the_active_grid_has_the_green_frame_and_the_storage_the_plain_one() -> void:
	start_with_standard_save()

	assert_eq(
		build_board(GridLayouts.GridName.ACTIVE).get_border_color(),
		ui_config.active_grid_border_color
	)
	assert_eq(
		build_board(GridLayouts.GridName.STORAGE).get_border_color(), ui_config.grid_border_color
	)


# Items


func test_a_grid_shows_the_items_of_its_own_grid_only() -> void:
	start_with_standard_save()

	assert_eq(instance_ids_of(build_board(GridLayouts.GridName.ACTIVE)), [HAT] as Array[String])
	assert_eq(
		instance_ids_of(build_board(GridLayouts.GridName.STORAGE)),
		(
			[
				"shoulders-1",
				"starter-0-iron_hat",
				"starter-1-copper_gloves",
				"starter-2-copper_boots",
			]
			as Array[String]
		)
	)


func test_an_item_sits_at_its_cell_inside_the_frame() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.STORAGE)

	assert_eq(view_of(board, STARTER_HAT).position, Vector2(BORDER, BORDER))
	assert_eq(view_of(board, SHOULDERS).position, Vector2(BORDER + 6 * CELL, BORDER))


func test_an_item_remembers_its_grid() -> void:
	start_with_standard_save()

	assert_eq(
		view_of(build_board(GridLayouts.GridName.ACTIVE), HAT).grid_name,
		GridLayouts.GridName.ACTIVE
	)
	assert_eq(
		view_of(build_board(GridLayouts.GridName.STORAGE), SHOULDERS).grid_name,
		GridLayouts.GridName.STORAGE
	)


func test_an_item_shows_its_upgrade_level() -> void:
	start_with_standard_save({HAT: 2})
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var badge := view_of(board, HAT).get_node("%UpgradeBadge") as Label
	assert_true(badge.visible)
	assert_eq(badge.text, "+2")


func test_the_tooltip_of_an_item_has_the_values_with_the_bonus_of_its_level() -> void:
	# Kupferhut auf Stufe 1 (+5 %): 5 * 1,05 = 5,25 Leben.
	start_with_standard_save({HAT: 1})
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var tooltip := view_of(board, HAT)._make_custom_tooltip("") as ItemTooltip
	add_child_autofree(tooltip)

	assert_eq((tooltip.get_node("%StatList").get_child(0) as Label).text, "+5,25 Leben")


func test_before_the_game_is_loaded_the_grid_is_empty_and_does_not_fail() -> void:
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(views_of(board).size(), 0)


func test_refreshing_twice_does_not_duplicate_the_items() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board.refresh()
	board.refresh()

	assert_eq(instance_ids_of(board), [HAT] as Array[String])


# Das Raster hört auf den GameState (je Signal ein Test, PATTERNS 23)


func test_the_grid_fills_when_the_game_is_loaded() -> void:
	var board := build_board(GridLayouts.GridName.ACTIVE)

	start_with_standard_save()

	assert_eq(instance_ids_of(board), [HAT] as Array[String])


func test_the_grid_follows_grid_changed() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	# Der Stand ändert sich hinter dem Rücken des Rasters, nur das eine Signal kommt.
	var other_active: Array[GridItemEntry] = [
		GridItemEntry.create("other-1", "warlock_ring", 3, 5, 0)
	]
	GameState.save_data = GameState.save_data.with_active_grid(other_active)

	GameState.grid_changed.emit()

	assert_eq(instance_ids_of(board), ["other-1"] as Array[String])


func test_the_grid_follows_item_upgrades_changed() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var upgrades: Dictionary[String, int] = {HAT: 3}
	GameState.save_data = GameState.save_data.with_item_upgrades(upgrades)

	GameState.item_upgrades_changed.emit()

	var badge := view_of(board, HAT).get_node("%UpgradeBadge") as Label
	assert_eq(badge.text, "+3")


func test_the_grid_follows_the_load_state() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	GameState.save_data = null
	GameState.load_state = GameState.LoadState.NOT_LOADED

	GameState.load_state_changed.emit(GameState.LoadState.NOT_LOADED)

	assert_eq(views_of(board).size(), 0)


func test_a_real_move_in_the_game_updates_both_grids() -> void:
	start_with_standard_save()
	var active_board := build_board(GridLayouts.GridName.ACTIVE)
	var storage_board := build_board(GridLayouts.GridName.STORAGE)
	var move := GridMove.create(
		STARTER_HAT, GridLayouts.GridName.ACTIVE, GridPlacement.create(2, 2, 0)
	)

	var outcome := GameState.move_grid_item(move)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(instance_ids_of(active_board), [HAT, STARTER_HAT] as Array[String])
	assert_null(view_of(storage_board, STARTER_HAT), "es liegt nicht mehr im Lager")

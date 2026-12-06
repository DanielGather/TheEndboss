extends ItemGridBoardTestCase

# Neu, ohne TS-Vorlage: `handlePointerUp` in InventoryGrids.tsx (TheIdle) ruft beim Loslassen auf
# einem gültigen Ziel `moveGridItem` des Stores. Hier ist es Godots `_drop_data(at_position, data)`
# am Raster: Es rechnet das Ziel wie die Vorschau (dieselbe Zelle unter dem Zeiger) und ruft
# `GameState.move_grid_item`; die Domain entscheidet (`plan_grid_move`), das Raster nicht. Ein
# gültiges Ablegen ändert den Spielstand, speichert einmal und meldet die Änderungen
# (`grid_changed`, bei einem Wechsel des aktiven Rasters `stats_changed`: Die Werte ändern sich
# sofort). Ein ungültiges Ablegen ändert nichts und meldet den Grund (`move_rejected`, Meldung der
# Domain). Godot ruft `_drop_data` nur nach einem `_can_drop_data` mit `true` auf; die Tests rufen
# beides selbst.
#
# Erwartete Werte (aus der Config, von Hand): Basis Leben 100 (character_config.tres), der Helm
# hat-1 würfelt +9 Leben, der Starter-Helm mit `give_starter_hat_values` +27 Leben; aktives Raster
# 4 x 6; gear_head 2 x 2, gear_shoulders 3 x 1. Der Standard-Spielstand steht in
# `ItemGridBoardTestCase`: hat-1 liegt im aktiven Raster.

const BASE_MAX_HP: float = 100.0
const CLOSE_ENOUGH: float = 0.0001


func _max_hp() -> float:
	return GameState.get_final_stats().max_hp.total


# Gültiges Ablegen


func test_dropping_on_a_free_spot_moves_the_item() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board._drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	var moved := find_entry(GameState.save_data.active_grid, STARTER_HAT)
	assert_not_null(moved, "das Item liegt im aktiven Raster")
	if moved == null:
		return
	assert_eq(moved.get_position(), Vector2i(2, 2))
	assert_eq(moved.rotation_quarter_turns, 0)
	assert_null(find_entry(GameState.save_data.storage_grid, STARTER_HAT), "nicht mehr im Lager")


func test_a_valid_drop_saves_the_game_once() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	board._drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	assert_eq(repository.saved_documents.size(), 1, "genau einmal gespeichert")
	assert_eq(repository.saved_documents[0], GameState.save_data.to_dict())


func test_a_valid_drop_announces_the_new_grids() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	watch_signals(GameState)

	board._drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	assert_signal_emit_count(GameState, "grid_changed", 1)


func test_a_valid_drop_raises_the_stats_at_once() -> void:
	# Ein zweiter Helm im aktiven Raster: 100 + 9 + 27 Leben.
	start_with_standard_save()
	give_starter_hat_values()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	assert_almost_eq(_max_hp(), BASE_MAX_HP + 9.0, CLOSE_ENOUGH)
	watch_signals(GameState)

	board._drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	assert_signal_emit_count(GameState, "stats_changed", 1)
	assert_almost_eq(_max_hp(), BASE_MAX_HP + 36.0, CLOSE_ENOUGH)


func test_dropping_out_of_the_active_grid_lowers_the_stats_at_once() -> void:
	start_with_standard_save()
	var storage_board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(GameState)

	storage_board._drop_data(pointer_for(6, 4, Vector2i(2, 2)), drag_data_of(HAT))

	assert_signal_emit_count(GameState, "stats_changed", 1)
	assert_almost_eq(_max_hp(), BASE_MAX_HP, CLOSE_ENOUGH)
	assert_not_null(find_entry(GameState.save_data.storage_grid, HAT), "es liegt jetzt im Lager")


func test_moving_within_the_storage_does_not_change_the_stats() -> void:
	start_with_standard_save()
	var storage_board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(GameState)

	storage_board._drop_data(pointer_for(6, 4, Vector2i(2, 2)), drag_data_of(STARTER_HAT))

	assert_signal_emit_count(GameState, "grid_changed", 1)
	assert_signal_not_emitted(GameState, "stats_changed")
	assert_eq(
		find_entry(GameState.save_data.storage_grid, STARTER_HAT).get_position(), Vector2i(6, 4)
	)


func test_a_turned_item_is_dropped_with_its_rotation() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var shoulders_data := drag_data_of(SHOULDERS)
	shoulders_data.rotate_clockwise()

	board._drop_data(pointer_at(3.5, 2.5), shoulders_data)

	var moved := find_entry(GameState.save_data.active_grid, SHOULDERS)
	assert_not_null(moved, "senkrecht passt es ins aktive Raster")
	if moved == null:
		return
	assert_eq(moved.rotation_quarter_turns, 1)
	assert_eq(moved.get_position(), Vector2i(3, 1))


func test_the_drop_uses_the_position_of_the_drop_not_the_last_preview() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var hat_data := drag_data_of(STARTER_HAT)
	board._can_drop_data(starter_hat_pointer_at(2, 4), hat_data)

	board._drop_data(starter_hat_pointer_at(2, 2), hat_data)

	assert_eq(
		find_entry(GameState.save_data.active_grid, STARTER_HAT).get_position(), Vector2i(2, 2)
	)


func test_a_valid_drop_clears_the_preview() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var hat_data := drag_data_of(STARTER_HAT)
	board._can_drop_data(starter_hat_pointer_at(2, 2), hat_data)

	board._drop_data(starter_hat_pointer_at(2, 2), hat_data)

	assert_false(board.has_preview())


func test_a_valid_drop_shows_the_item_in_its_new_grid() -> void:
	start_with_standard_save()
	var active_board := build_board(GridLayouts.GridName.ACTIVE)
	var storage_board := build_board(GridLayouts.GridName.STORAGE)

	active_board._drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	assert_not_null(view_of(active_board, STARTER_HAT))
	assert_null(view_of(storage_board, STARTER_HAT))


func test_a_valid_drop_reports_no_rejection() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	watch_signals(board)

	board._drop_data(starter_hat_pointer_at(2, 2), drag_data_of(STARTER_HAT))

	assert_signal_not_emitted(board, "move_rejected")


# Ungültiges Ablegen ändert nichts


func test_dropping_on_an_occupied_spot_changes_nothing() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var state_before := GameState.save_data
	watch_signals(GameState)

	board._drop_data(starter_hat_pointer_at(1, 1), drag_data_of(STARTER_HAT))

	assert_same(GameState.save_data, state_before, "der Spielstand bleibt dasselbe Objekt")
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")
	assert_signal_not_emitted(GameState, "grid_changed")
	assert_signal_not_emitted(GameState, "stats_changed")


func test_dropping_on_an_occupied_spot_reports_the_reason_of_the_domain() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	watch_signals(board)

	board._drop_data(starter_hat_pointer_at(1, 1), drag_data_of(STARTER_HAT))

	assert_signal_emit_count(board, "move_rejected", 1)
	assert_signal_emitted_with_parameters(
		board, "move_rejected", ["Das Item überlappt ein anderes Item."]
	)


func test_dropping_beyond_the_edge_changes_nothing_and_says_why() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var state_before := GameState.save_data
	watch_signals(board)

	board._drop_data(starter_hat_pointer_at(7, 2), drag_data_of(STARTER_HAT))

	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0)
	assert_signal_emitted_with_parameters(
		board, "move_rejected", ["Das Item ragt über den Rand des Rasters hinaus."]
	)


func test_an_invalid_drop_clears_the_preview() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var hat_data := drag_data_of(STARTER_HAT)
	board._can_drop_data(starter_hat_pointer_at(1, 1), hat_data)

	board._drop_data(starter_hat_pointer_at(1, 1), hat_data)

	assert_false(board.has_preview())


func test_data_that_is_no_drag_of_an_item_changes_nothing() -> void:
	start_with_standard_save()
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var state_before := GameState.save_data
	watch_signals(board)

	board._drop_data(pointer_at(2.0, 2.0), "a text")

	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0)
	assert_signal_not_emitted(board, "move_rejected")


func test_without_a_game_a_drop_changes_nothing_and_says_so() -> void:
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var drag_data := GridDragData.create(STARTER_HAT, "gear_head", GridLayouts.GridName.STORAGE, 0)
	watch_signals(board)

	board._drop_data(starter_hat_pointer_at(2, 2), drag_data)

	assert_eq(repository.saved_documents.size(), 0)
	assert_signal_emitted_with_parameters(
		board, "move_rejected", ["Es ist kein Spielstand geladen."]
	)


# Vorschau und Ablegen sind einig


func test_what_the_preview_allows_the_drop_does() -> void:
	# Je Zielposition: `_can_drop_data` sagt ja oder nein, und `_drop_data` verschiebt genau dann.
	var positions: Array[Vector2i] = [
		Vector2i(2, 2),
		Vector2i(1, 1),
		Vector2i(3, 2),
		Vector2i(0, 4),
		Vector2i(2, 5),
		Vector2i(-1, 0)
	]
	for target in positions:
		start_with_standard_save()
		var board := build_board(GridLayouts.GridName.ACTIVE)
		var hat_data := drag_data_of(STARTER_HAT)
		var pointer := starter_hat_pointer_at(target.x, target.y)

		var can_drop := board._can_drop_data(pointer, hat_data)
		board._drop_data(pointer, hat_data)

		var moved := find_entry(GameState.save_data.active_grid, STARTER_HAT) != null
		assert_eq(moved, can_drop, "Ziel %s" % target)

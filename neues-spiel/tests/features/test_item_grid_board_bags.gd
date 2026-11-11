extends BagUiTestCase

# Neu (PRD Inventar 3.1, 3.3, 4.2 bis 4.4): Das Raster zeigt Material als Stapel und Taschen mit
# Marke und Streifen, hat für das Innere einer Tasche ein eigenes Raster, legt Items beim Ablegen
# auf eine Tasche hinein (blaue Vorschau, rot wenn es nicht geht), legt Stapel zusammen und meldet
# Doppelklick, Rechtsklick und Shift + Klick. Die Entscheidungen trifft die Domain
# (test_inventory_transfer.gd); hier geht es um Anzeige, Vorschau und Meldungen des Rasters. Aufbau
# des Spielstands: `BagUiTestCase`.

# Anzeige


func test_the_storage_shows_a_bag_with_marker_stripes_and_the_lines_of_the_tooltip() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var bag_view := view_of(board, BAG)

	assert_not_null(bag_view)
	assert_eq(bag_view.marker_text, "▦ 5×4")
	assert_true(bag_view.has_stripes)
	assert_has(bag_view.extra_tooltip_lines, "Innen 5×4 · Material")
	assert_has(bag_view.extra_tooltip_lines, "Doppelklick oder Rechtsklick öffnet")


func test_a_stack_shows_its_count_and_how_full_it_is() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var stack_view := view_of(board, ORE_A)

	assert_eq(stack_view.stack_count, 30)
	assert_has(stack_view.extra_tooltip_lines, "30 / 50 im Stapel")
	assert_eq((stack_view.get_node("%CountLabel") as Label).text, "30")
	assert_true((stack_view.get_node("%CountLabel") as Label).visible)


func test_gear_has_neither_count_nor_marker() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var gear_view := view_of(board, STARTER_HAT)

	assert_false((gear_view.get_node("%CountLabel") as Label).visible)
	assert_false((gear_view.get_node("%MarkerLabel") as Label).visible)
	assert_false(gear_view.has_stripes)


func test_the_board_of_a_bag_shows_its_contents_and_has_the_inner_size() -> void:
	start_with_bags()

	var board := build_bag_board(PACK)

	assert_eq(instance_ids_of(board), [PACK_RING] as Array[String])
	assert_eq(
		board.custom_minimum_size, Vector2(5.0, 5.0) * CELL + Vector2(2.0 * BORDER, 2.0 * BORDER)
	)
	assert_eq(board.get_container_id(), PACK)


func test_a_bag_that_is_gone_leaves_an_empty_board_without_cells() -> void:
	start_with_bags()
	var board := build_bag_board("no-such-bag")

	assert_eq(board.custom_minimum_size, Vector2(2.0 * BORDER, 2.0 * BORDER))
	assert_eq(views_of(board).size(), 0)


func test_the_open_bags_get_the_green_inner_border() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)

	board.set_open_bag_ids([BAG] as Array[String])

	assert_true(view_of(board, BAG).is_open())
	assert_false(view_of(board, PACK).is_open())


# Klicks der Items


func test_a_right_click_on_a_bag_asks_to_open_it_instead_of_selecting_it() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	view_of(board, BAG).selected.emit(BAG)

	assert_signal_emitted_with_parameters(board, "bag_open_requested", [BAG])
	assert_signal_not_emitted(board, "item_selected")


func test_a_right_click_on_gear_still_selects_it_for_upgrading() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	view_of(board, STARTER_HAT).selected.emit(STARTER_HAT)

	assert_signal_emitted_with_parameters(board, "item_selected", [STARTER_HAT])
	assert_signal_not_emitted(board, "bag_open_requested")


func test_a_double_click_on_a_bag_asks_to_open_it_but_not_on_gear() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	view_of(board, STARTER_HAT).activated.emit(STARTER_HAT)
	assert_signal_not_emitted(board, "bag_open_requested")
	view_of(board, PACK).activated.emit(PACK)

	assert_signal_emitted_with_parameters(board, "bag_open_requested", [PACK])


func test_a_shift_click_is_passed_on() -> void:
	start_with_bags()
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	view_of(board, STARTER_HAT).quick_move_requested.emit(STARTER_HAT)

	assert_signal_emitted_with_parameters(board, "quick_move_requested", [STARTER_HAT])

extends GridItemViewTestCase

# Neu (PRD Inventar 3.1, 3.3): Das Item im Raster kann seit den Taschen auch Material (Stapel mit
# Mengenzahl) oder eine Tasche (Marke, Streifenmuster, grüner Rand bei offenem Fenster) sein, und es
# meldet Doppelklick und Shift + Klick. Die Ansicht rechnet nichts: Sie zeigt, was das Raster ihr
# gibt.


func _build_stack(count: int) -> GridItemView:
	var view := add_child_autofree(ViewScene.instantiate()) as GridItemView
	var item := game_content.get_item("raw_ore_copper")
	var grid_entry := GridItemEntry.create("stack-1", item.id, 3, 2, 0, false, count)
	view.show_entry(grid_entry, GridLayouts.GridName.STORAGE, item, StatBlock.new(), 0)
	return view


func _build_bag() -> GridItemView:
	var view := ViewScene.instantiate() as GridItemView
	view.marker_text = "▦ 5×4"
	view.has_stripes = true
	add_child_autofree(view)
	var item := game_content.get_item("bag_ore")
	view.show_entry(
		GridItemEntry.create("bag-1", item.id, 0, 0, 0),
		GridLayouts.GridName.STORAGE,
		item,
		StatBlock.new(),
		0
	)
	return view


func _shift_click() -> InputEventMouseButton:
	var click := left_click()
	click.shift_pressed = true
	return click


func _double_click() -> InputEventMouseButton:
	var click := left_click()
	click.double_click = true
	return click


func test_a_stack_fills_one_cell_and_shows_its_count() -> void:
	var view := _build_stack(27)

	assert_eq(view.size, Vector2(CELL, CELL))
	assert_eq(view.stack_count, 27)
	assert_true((view.get_node("%CountLabel") as Label).visible)
	assert_eq((view.get_node("%CountLabel") as Label).text, "27")


func test_the_count_sits_in_the_lower_right_corner() -> void:
	var view := _build_stack(27)
	var label := view.get_node("%CountLabel") as Label

	assert_gt(label.position.x, CELL / 2.0)
	assert_gt(label.position.y, CELL / 2.0)


func test_a_bag_has_the_size_of_its_outer_shape_and_a_marker() -> void:
	var view := _build_bag()

	assert_eq(view.size, Vector2(2.0, 2.0) * CELL, "Erzbeutel 2 x 2")
	assert_true((view.get_node("%MarkerLabel") as Label).visible)
	assert_eq((view.get_node("%MarkerLabel") as Label).text, "▦ 5×4")
	assert_false((view.get_node("%CountLabel") as Label).visible, "eine Tasche stapelt nicht")


func test_an_open_bag_can_be_marked_and_unmarked() -> void:
	var view := _build_bag()

	view.set_open(true)
	assert_true(view.is_open())
	view.set_open(false)

	assert_false(view.is_open())


func test_the_view_names_the_container_it_lies_in() -> void:
	var view := build_view("gear_head", 0, 0, GridLayouts.GridName.ACTIVE)
	assert_eq(view.get_container_id(), ContainerIds.ACTIVE)

	var stack_view := _build_stack(5)
	assert_eq(stack_view.get_container_id(), ContainerIds.STORAGE)
	stack_view.container_id = "pack-1"
	assert_eq(stack_view.get_container_id(), "pack-1")


func test_the_drag_data_carries_the_container_of_the_item() -> void:
	var view := _build_stack(5)
	view.container_id = "pack-1"

	var drag_data := view._get_drag_data(Vector2.ZERO) as GridDragData

	assert_eq(drag_data.source_container_id, "pack-1")
	assert_eq(drag_data.item_id, "raw_ore_copper")


func test_a_shift_click_asks_for_a_quick_move_and_a_plain_click_does_not() -> void:
	var view := _build_stack(5)
	watch_signals(view)

	view._gui_input(left_click())
	assert_signal_not_emitted(view, "quick_move_requested")
	view._gui_input(_shift_click())

	assert_signal_emitted_with_parameters(view, "quick_move_requested", ["stack-1"])


func test_a_double_click_reports_the_activation() -> void:
	var view := _build_bag()
	watch_signals(view)

	view._gui_input(_double_click())

	assert_signal_emitted_with_parameters(view, "activated", ["bag-1"])


func test_a_right_click_still_reports_the_selection() -> void:
	var view := _build_bag()
	watch_signals(view)

	view._gui_input(right_click())

	assert_signal_emitted_with_parameters(view, "selected", ["bag-1"])

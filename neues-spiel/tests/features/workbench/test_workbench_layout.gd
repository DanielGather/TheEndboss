extends WorkbenchTestCase

# Schmiede-Fenster überarbeitet (08.12.): Aufteilung der Werkbank – Stück, Liste der Schritte und
# gewählter Schritt nebeneinander, schmal untereinander; die Essenzen in den Spalten der Config.


func test_the_columns_stand_side_by_side_or_stacked() -> void:
	start_workbench()
	var panel := panel_with_hat()
	await wait_process_frames(2)
	var piece_column := _node(panel, "PieceSlot").get_parent().get_parent() as Control
	var step_area := _node(panel, "StepArea")

	assert_true(step_area.global_position.x > piece_column.global_position.x)
	assert_almost_eq(step_area.global_position.y, piece_column.global_position.y, 1.0)

	panel.is_stacked = true
	await wait_process_frames(2)

	assert_true(step_area.global_position.y >= piece_column.get_global_rect().end.y)


func test_the_essences_stand_in_the_columns_of_the_config() -> void:
	start_workbench()
	var panel := panel_with_hat()

	var grid := _node(panel, "OptionsBox").find_children("*", "GridContainer", true, false)[0]

	assert_eq((grid as GridContainer).columns, panel.ui_config.essence_columns)


func _node(panel: WorkbenchPanel, unique_name: String) -> Control:
	return panel.get_node("%" + unique_name) as Control


func test_the_choice_area_is_as_high_as_the_choice_after_a_step_switch() -> void:
	start_workbench()
	var panel := panel_with_hat(&"add_socket")
	await wait_process_frames(4)
	var scroll := _node(panel, "DetailScroll") as ScrollContainer
	var box := scroll.get_child(0) as Control

	panel.select_action(&"corrupt")
	await wait_process_frames(4)

	assert_almost_eq(scroll.custom_minimum_size.y, box.get_combined_minimum_size().y, 0.5)
	assert_false(scroll.get_v_scroll_bar().visible)

	panel.select_action(&"add_socket")
	await wait_process_frames(4)

	assert_almost_eq(scroll.custom_minimum_size.y, box.get_combined_minimum_size().y, 0.5)

extends ItemDetailPanelTestCase

# Zu test_item_detail_panel.gd: "Zerstören" fragt erst nach (Rückfrage mit dem Namen des Items),
# Abbrechen behält das Item, Bestätigen zerstört es samt seinen gewürfelten Werten. Erwartete
# Werte: siehe `ItemDetailPanelTestCase`.


func _destroy_button(panel: ItemDetailPanel) -> Button:
	return panel.get_node("%DestroyButton") as Button


func test_the_destroy_button_asks_before_it_destroys() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	_destroy_button(panel).pressed.emit()

	assert_true(is_shown(panel, "ConfirmDestroy"))
	assert_false(is_shown(panel, "DestroyButton"))
	assert_true(
		label_text(panel, "ConfirmDestroyLabel").begins_with("Warlock-Helm wirklich zerstören?")
	)
	assert_true(GameState.save_data.active_grid.size() > 0, "noch nichts zerstört")


func test_cancelling_keeps_the_item() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_destroy_button(panel).pressed.emit()

	(panel.get_node("%CancelDestroyButton") as Button).pressed.emit()

	assert_false(is_shown(panel, "ConfirmDestroy"))
	assert_true(is_shown(panel, "DestroyButton"))
	assert_eq(GameState.save_data.active_grid.size(), 1)


func test_confirming_destroys_the_item() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_destroy_button(panel).pressed.emit()

	(panel.get_node("%ConfirmDestroyButton") as Button).pressed.emit()

	assert_eq(GameState.save_data.active_grid.size(), 0)
	assert_null(GameState.save_data.meta_progression.gear.get_affixes(HAT), "samt Werten")
	assert_false(is_shown(panel, "Content"), "das Item ist weg, nichts mehr gewählt")


func test_choosing_another_item_closes_the_question() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()
	_destroy_button(panel).pressed.emit()

	panel.show_selection(RING)

	assert_false(is_shown(panel, "ConfirmDestroy"))
	assert_true(is_shown(panel, "DestroyButton"))

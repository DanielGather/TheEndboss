extends ItemDetailPanelTestCase

# Neu, ohne TS-Vorlage (PRD Gold 4, Etappe 3): "Verkaufen" im Detail-Fenster, mit Rückfrage und
# Vergleich zum Einschmelzen. Warlock-Ring im Lager = 40 Gold; der Warlock-Helm liegt im aktiven
# Raster.


func _button(panel: ItemDetailPanel, unique_name: String) -> Button:
	return panel.get_node("%" + unique_name) as Button


func _build_with_ring() -> ItemDetailPanel:
	start_with_hat()
	var panel := build_panel()
	panel.show_selection(RING)
	return panel


func test_the_button_names_the_gold_and_asks_first() -> void:
	var panel := _build_with_ring()
	assert_eq(_button(panel, "SellButton").text, "Verkaufen (40 Gold)")
	assert_false(_button(panel, "SellButton").disabled)

	_button(panel, "SellButton").pressed.emit()

	assert_true(is_shown(panel, "ConfirmSale"))
	var question := label_text(panel, "ConfirmSaleLabel")
	assert_string_contains(question, "für 40 Gold verkaufen? Das ist endgültig.")
	assert_string_contains(question, "Einschmelzen brächte: 1× Große Essenz", "T4-Ring")
	assert_eq(GameState.get_gold_amount(), 0)


func test_confirming_sells_the_piece() -> void:
	var panel := _build_with_ring()
	_button(panel, "SellButton").pressed.emit()

	_button(panel, "ConfirmSaleButton").pressed.emit()

	assert_eq(GameState.get_gold_amount(), 40)
	assert_false(GameState.save_data.holdings.has_instance(RING))
	assert_eq(label_text(panel, "SalvageDoneLabel"), "Verkauft: +40 Gold")


func test_cancelling_keeps_the_piece() -> void:
	var panel := _build_with_ring()
	_button(panel, "SellButton").pressed.emit()

	_button(panel, "CancelSaleButton").pressed.emit()

	assert_false(is_shown(panel, "ConfirmSale"))
	assert_true(GameState.save_data.holdings.has_instance(RING))


func test_only_one_question_is_open() -> void:
	var panel := _build_with_ring()
	_button(panel, "SellButton").pressed.emit()

	_button(panel, "SalvageButton").pressed.emit()
	assert_false(is_shown(panel, "ConfirmSale"))
	assert_true(is_shown(panel, "ConfirmSalvage"))

	_button(panel, "DestroyButton").pressed.emit()
	assert_false(is_shown(panel, "ConfirmSalvage"))


func test_a_piece_in_the_active_grid_cannot_be_sold() -> void:
	start_with_hat()
	var panel := build_panel_with_hat_selected()

	assert_true(_button(panel, "SellButton").disabled)
	assert_string_contains(
		_button(panel, "SellButton").tooltip_text, "nicht aus dem aktiven Raster"
	)

extends BagUiTestCase

# Neu, ohne TS-Vorlage (Wunsch von Daniel, 24.11.2026): Knopf „Alles einsammeln“ im Erzbeutel.

const BagWindowScene = preload("res://src/features/inventory_window/bag_window_content.tscn")


func _build_window(bag_instance_id: String) -> BagWindowContent:
	var content := BagWindowScene.instantiate() as BagWindowContent
	content.setup(bag_instance_id)
	return add_child_autofree(content) as BagWindowContent


func _button_of(window: BagWindowContent) -> Button:
	return window.get_node("%CollectButton") as Button


func test_only_the_ore_pouch_has_the_button() -> void:
	start_with_bags()

	assert_true(_button_of(_build_window(BAG)).visible)
	assert_eq(_button_of(_build_window(BAG)).text, "Alles einsammeln · 70 Stück")
	assert_false(_button_of(_build_window(PACK)).visible)


func test_the_button_collects_saves_and_reports() -> void:
	start_with_bags()
	var window := _build_window(BAG)
	watch_signals(window.get_board())
	var saves_before := repository.saved_documents.size()

	_button_of(window).pressed.emit()

	var holdings := GameState.save_data.holdings
	assert_null(holdings.find_entry(ORE_A))
	assert_null(holdings.find_entry(ORE_B))
	assert_eq(holdings.get_bag_entries(BAG).size(), 2, "50 + 20")
	assert_eq(repository.saved_documents.size(), saves_before + 1)
	assert_signal_emitted_with_parameters(
		window.get_board(), "toast_requested", ["70 Stück eingesammelt"]
	)


func test_without_loose_ore_it_says_so() -> void:
	start_with_bags()
	var window := _build_window(BAG)
	_button_of(window).pressed.emit()
	watch_signals(window.get_board())

	_button_of(window).pressed.emit()

	assert_signal_emitted(window.get_board(), "move_rejected")

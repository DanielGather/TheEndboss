extends BagUiTestCase

# Neu, ohne TS-Vorlage (PRD Essenzen 3, Etappe 3): Zusammenführen in der Essenz-Tasche. Eine Essenz
# auf eine gleiche gezogen wird zur größeren (Ton, Kurzmeldung, Aufleuchten); der Knopf "Alles
# zusammenführen" steht nur im Fenster der Essenz-Tasche. Spielstand wie in `BagUiTestCase`, dazu
# die Essenz-Tasche "ess-1" bei 0,8 mit "small-a" (3) bei 0,0 und "small-b" (2) bei 1,0.

const BagWindowScene = preload("res://src/features/inventory_window/bag_window_content.tscn")
const ESS: String = "ess-1"


func _start_with_essence_bag(count_a: int = 3, count_b: int = 2) -> void:
	start_with_bags()
	var holdings := GameState.save_data.holdings
	var storage: Array[GridItemEntry] = holdings.storage_grid.duplicate()
	storage.append(GridItemEntry.create(ESS, "bag_essence", 0, 8, 0))
	var bag_entries: Array[GridItemEntry] = [
		GridItemEntry.create("small-a", "essence_small", 0, 0, 0, false, count_a),
		GridItemEntry.create("small-b", "essence_small", 1, 0, 0, false, count_b),
	]
	start_game_with(
		GameState.save_data.with_holdings(
			holdings.with_storage_grid(storage).with_bag_entries(ESS, bag_entries)
		)
	)


func _count(item_id: String) -> int:
	var total := 0
	for grid_entry in GameState.save_data.holdings.get_bag_entries(ESS):
		if grid_entry.item_id == item_id:
			total += grid_entry.count
	return total


func _build_window(bag_instance_id: String) -> BagWindowContent:
	var content := BagWindowScene.instantiate() as BagWindowContent
	content.setup(bag_instance_id)
	return add_child_autofree(content) as BagWindowContent


func test_dropping_an_essence_on_the_same_one_merges_them() -> void:
	_start_with_essence_bag()
	var board := build_bag_board(ESS)
	watch_signals(board)

	board._drop_data(pointer_at(1.5, 0.5), bag_drag_data_of("small-a", ESS))

	assert_eq(_count("essence_medium"), 2)
	assert_eq(_count("essence_small"), 1)
	assert_signal_emitted_with_parameters(board, "toast_requested", ["+2 Mittlere Essenz"])
	assert_gt(repository.saved_documents.size(), 0, "gespeichert")


func test_two_full_stacks_can_still_be_dropped_on_each_other() -> void:
	_start_with_essence_bag(50, 50)
	var board := build_bag_board(ESS)

	assert_true(board._can_drop_data(pointer_at(1.5, 0.5), bag_drag_data_of("small-a", ESS)))
	board._drop_data(pointer_at(1.5, 0.5), bag_drag_data_of("small-a", ESS))

	assert_eq(_count("essence_medium"), 50)
	assert_eq(_count("essence_small"), 0)


func test_the_new_essences_light_up() -> void:
	_start_with_essence_bag()
	var board := build_bag_board(ESS)

	board._drop_data(pointer_at(1.5, 0.5), bag_drag_data_of("small-a", ESS))

	var lit := 0
	for view in views_of(board):
		if view.modulate != Color.WHITE:
			lit += 1
	assert_eq(lit, 1, "nur die neue mittlere Essenz")


func test_the_merge_all_button_shows_only_in_the_essence_bag() -> void:
	_start_with_essence_bag()

	var essence_window := _build_window(ESS)
	var ore_window := _build_window(BAG)

	var essence_button := essence_window.get_node("%MergeAllButton") as Button
	assert_true(essence_button.visible)
	assert_eq(essence_button.text, "Alles zusammenführen")
	assert_false((ore_window.get_node("%MergeAllButton") as Button).visible)


func test_the_merge_all_button_merges_every_pair() -> void:
	_start_with_essence_bag(3, 1)
	var window := _build_window(ESS)

	(window.get_node("%MergeAllButton") as Button).pressed.emit()

	assert_eq(_count("essence_small"), 0)
	assert_eq(_count("essence_medium"), 0)
	assert_eq(_count("essence_large"), 1)


func test_merge_all_without_pairs_changes_nothing_and_says_why() -> void:
	_start_with_essence_bag(1, 1)
	GameState.merge_all_essences(ESS)
	var window := _build_window(ESS)
	watch_signals(window.get_board())

	(window.get_node("%MergeAllButton") as Button).pressed.emit()

	assert_eq(_count("essence_medium"), 1)
	assert_signal_emitted(window.get_board(), "move_rejected")

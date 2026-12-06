extends GameStateTestCase

# Neu (PRD Inventar 4.2 bis 4.4): Die Aktionen zwischen Containern des `GameState`: in eine Tasche
# verschieben (`move_grid_item` mit `GridMove.create_in_bag`), auf eine Tasche ziehen
# (`transfer_item`), Stapel zusammenlegen (`merge_stacks`) und Shift + Klick (`quick_move_item`).
# Die Entscheidungen selbst (`InventoryTransfer`, `plan_grid_move`) prüfen
# test_inventory_transfer.gd und test_inventory_grid_move_bags.gd; hier geht es um Zustand, Signale
# und Speichern. Der
# Testcharakter hat die drei Taschen und einen Hut "hat-1" im Lager (`SaveData.create_new` mit den
# Starter-Taschen).

const BACKPACK: String = "starter-bag-1-bag_leather_backpack"
const ORE_BAG: String = "starter-bag-0-bag_ore"


## Ein neuer Charakter mit den drei Taschen im Lager, einem Hut ("hat-1" bei 6,6) und zwei
## Erzstapeln ("ore-a" 30 bei 8,6 und "ore-b" 40 bei 9,6).
func _character() -> SaveData:
	var content := game_content.duplicate() as GameContent
	content.inventory_grid_config = content.inventory_grid_config.duplicate() as InventoryGridConfig
	content.inventory_grid_config.starter_storage_item_ids = [] as Array[String]
	content.inventory_grid_config.starter_bag_item_ids = (
		["bag_ore", "bag_leather_backpack", "bag_jewelry_box"] as Array[String]
	)
	var base := SaveData.create_new(content)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(HAT, "gear_head", 6, 6, 0))
	storage.append(GridItemEntry.create("ore-a", "raw_ore_copper", 8, 6, 0, false, 30))
	storage.append(GridItemEntry.create("ore-b", "raw_ore_copper", 9, 6, 0, false, 40))
	return base.with_storage_grid(storage)


func test_moving_an_item_into_a_bag_at_a_chosen_cell() -> void:
	start_with(_character())
	var move := GridMove.create_in_bag(HAT, BACKPACK, GridPlacement.create(1, 1, 0))

	var outcome := game_state.move_grid_item(move)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(
		GridFixture.describe(game_state.save_data.holdings.get_bag_entries(BACKPACK)),
		["hat-1:gear_head@1,1/0"]
	)
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_saved_once()


func test_a_move_into_a_bag_that_refuses_the_item_changes_nothing() -> void:
	start_with(_character())
	var state_before := game_state.save_data
	var move := GridMove.create_in_bag(HAT, ORE_BAG, GridPlacement.create(0, 0, 0))

	var outcome := game_state.move_grid_item(move)

	assert_rejected_without_effect(outcome, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM, state_before)


func test_dropping_an_item_on_a_bag_puts_it_in_and_reports_where() -> void:
	start_with(_character())

	var outcome := game_state.transfer_item(HAT, BACKPACK)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	var plan := outcome as TransferPlan
	assert_eq(plan.target_container_id, BACKPACK)
	assert_eq(plan.moved_count, 1)
	assert_eq(game_state.save_data.holdings.find_container_id(HAT), BACKPACK)
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_saved_once()


func test_a_refused_transfer_changes_nothing() -> void:
	start_with(_character())
	var state_before := game_state.save_data

	var outcome := game_state.transfer_item(HAT, ORE_BAG)

	assert_rejected_without_effect(outcome, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM, state_before)


func test_the_check_of_a_transfer_changes_nothing_and_names_the_same_failure() -> void:
	start_with(_character())
	var state_before := game_state.save_data

	var ok_check := game_state.check_item_transfer(HAT, BACKPACK)
	var refused_check := game_state.check_item_transfer(HAT, ORE_BAG)

	assert_true(ok_check.is_ok)
	assert_eq(refused_check.code, ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)
	assert_same(game_state.save_data, state_before)
	assert_not_saved()


func test_merging_two_stacks_announces_the_inventory_and_saves() -> void:
	start_with(_character())

	var outcome := game_state.merge_stacks("ore-a", "ore-b")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq((outcome as TransferPlan).moved_count, 10)
	assert_eq(game_state.save_data.holdings.find_entry("ore-b").count, 50)
	assert_eq(game_state.save_data.holdings.find_entry("ore-a").count, 20)
	assert_eq(
		game_state.save_data.holdings.count_of("raw_ore_copper"), 70, "es geht nichts verloren"
	)
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_signal_not_emitted(game_state, "inventory_changed")
	assert_saved_once()


func test_merging_stacks_that_do_not_fit_together_is_refused() -> void:
	start_with(_character())
	var state_before := game_state.save_data

	var outcome := game_state.merge_stacks("ore-a", HAT)

	assert_rejected_without_effect(outcome, ErrorCodes.STACK_MERGE_INVALID, state_before)
	assert_eq(game_state.check_stack_merge("ore-a", HAT).code, ErrorCodes.STACK_MERGE_INVALID)
	assert_true(game_state.check_stack_merge("ore-a", "ore-b").is_ok)


func test_shift_click_sends_the_item_into_an_open_window() -> void:
	start_with(_character())
	var open: Array[String] = [BACKPACK]

	var outcome := game_state.quick_move_item(HAT, open)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq((outcome as TransferPlan).target_container_id, BACKPACK)
	assert_saved_once()


func test_shift_click_without_a_place_changes_nothing() -> void:
	start_with(_character())
	var state_before := game_state.save_data
	var no_windows: Array[String] = []

	var outcome := game_state.quick_move_item("ore-a", no_windows)

	assert_rejected_without_effect(outcome, ErrorCodes.QUICK_MOVE_NO_PLACE, state_before)


func test_the_actions_need_a_loaded_game() -> void:
	var no_windows: Array[String] = []

	assert_eq(game_state.transfer_item(HAT, BACKPACK).code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(game_state.merge_stacks("a", "b").code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(game_state.quick_move_item(HAT, no_windows).code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(game_state.check_item_transfer(HAT, BACKPACK).code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(game_state.check_stack_merge("a", "b").code, ErrorCodes.GAME_STATE_NOT_LOADED)

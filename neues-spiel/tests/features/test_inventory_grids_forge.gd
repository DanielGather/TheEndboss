extends BagUiTestCase

# Neu (PRD Inventar 5.3, Akzeptanzkriterium 17): Die Schmiede als Item im Lager. Doppelklick öffnet
# ihr Fenster mit Rezeptliste, drei Fächern, Chancenzeile, Zusatz-Wahl und drei Knöpfen. Spielstand:
# die Schmiede "forge-1" im Lager bei 6,2 (3 x 3), dazu `start_with_forge`.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "forge-1"
const INPUT: String = "forge-1/ingots"
const ADDITIVE: String = "forge-1/additive"
const OUTPUT: String = "forge-1/output"


func start_with_forge(
	ingots: Array = [], additive: Array = [], loose: Dictionary[String, int] = {}, level: int = 1
) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_forge", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	holdings = holdings.with_container_entries(INPUT, _stacks("in", ingots))
	holdings = holdings.with_container_entries(ADDITIVE, _stacks("add", additive))
	holdings = SaveFixture.holdings_with(loose, game_content, holdings)
	var level_xp := game_content.get_level_curve(Skills.SkillType.SMITHING).xp_to_reach_level(level)
	var skills := base.skills.with_progress(
		Skills.SkillType.SMITHING, SkillProgress.create(level, level_xp)
	)
	start_game_with(base.with_holdings(holdings).with_skills(skills))


func _stacks(prefix: String, stacks: Array) -> Array[GridItemEntry]:
	var entries: Array[GridItemEntry] = []
	for stack_index in stacks.size():
		entries.append(
			GridItemEntry.create(
				"%s-%d" % [prefix, stack_index],
				stacks[stack_index][0],
				stack_index % 2,
				stack_index / 2,
				0,
				false,
				stacks[stack_index][1]
			)
		)
	return entries


func _build_grids() -> InventoryGrids:
	return add_child_autofree(GridsScene.instantiate()) as InventoryGrids


func _manager(grids: InventoryGrids) -> InventoryWindowManager:
	return grids.get_node("%WindowManager") as InventoryWindowManager


func _open_forge(grids: InventoryGrids) -> ForgeWindowContent:
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var window := _manager(grids).get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as ForgeWindowContent


func _button(content: ForgeWindowContent, button_name: String) -> Button:
	return content.get_node("%" + button_name) as Button


func _recipe_button(content: ForgeWindowContent, label_start: String) -> Button:
	for recipe_button in (content.get_node("%RecipeList") as VBoxContainer).find_children(
		"*", "Button", true, false
	):
		if (recipe_button as Button).text.begins_with(label_start):
			return recipe_button as Button
	return null


func test_the_forge_shows_the_marker_and_opens_a_window_with_three_compartments() -> void:
	start_with_forge()
	var board := build_board(GridLayouts.GridName.STORAGE)
	assert_eq(view_of(board, STATION).marker_text, "⚒")
	var grids := _build_grids()

	var content := _open_forge(grids)

	assert_eq(_manager(grids).get_open_window(StringName(STATION)).get_title(), "Schmiede")
	var container_ids: Array[String] = []
	for compartment_board in content.get_boards():
		container_ids.append(compartment_board.get_container_id())
	assert_eq(container_ids, [INPUT, ADDITIVE, OUTPUT] as Array[String])


func test_the_recipes_are_in_a_picker_grouped_by_ingot_with_cost_and_stats() -> void:
	start_with_forge()
	var grids := _build_grids()

	var content := _open_forge(grids)

	assert_false((content.get_node("%PickerPage") as Control).visible)
	assert_not_null(_recipe_button(content, "Kupferhut · 3 Barren"))
	assert_false(_recipe_button(content, "Kupferhut").disabled)
	var list := content.get_node("%RecipeList") as VBoxContainer
	var first_heading := list.get_child(0) as Label
	assert_eq(first_heading.text, "Kupferbarren")
	assert_gt(list.find_children("*", "ItemStatList", true, false).size(), 0)


func test_the_pick_button_opens_the_picker_and_a_choice_closes_it() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)

	_button(content, "PickRecipeButton").pressed.emit()
	assert_true((content.get_node("%PickerPage") as Control).visible)
	assert_false((content.get_node("%MainPage") as Control).visible)

	_recipe_button(content, "Kupferhut").pressed.emit()
	assert_false((content.get_node("%PickerPage") as Control).visible)
	assert_true((content.get_node("%MainPage") as Control).visible)
	assert_string_contains((content.get_node("%InfoLabel") as Label).text, "Kupferhut")


func test_the_back_button_closes_the_picker_without_a_choice() -> void:
	start_with_forge()
	var grids := _build_grids()
	var content := _open_forge(grids)
	_button(content, "PickRecipeButton").pressed.emit()

	_button(content, "BackButton").pressed.emit()

	assert_true((content.get_node("%MainPage") as Control).visible)
	assert_eq((content.get_node("%InfoLabel") as Label).text, "Wähle ein Rezept.")


func test_nothing_is_selected_at_first_and_forging_is_off() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()

	var content := _open_forge(grids)

	assert_eq((content.get_node("%InfoLabel") as Label).text, "Wähle ein Rezept.")
	assert_true(_button(content, "ForgeButton").disabled)


func test_choosing_a_recipe_shows_it_and_the_chances_without_an_additive() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)

	_recipe_button(content, "Kupferhut").pressed.emit()

	assert_eq(
		(content.get_node("%InfoLabel") as Label).text,
		"Kupferhut · 3 Barren · in der Schmiede: 10 Barren"
	)
	var chance_text := (content.get_node("%ChanceLabel") as RichTextLabel).get_parsed_text()
	assert_eq(chance_text, "Normal 75 % · Gut 20 % · Erlesen 5 %")
	assert_false(_button(content, "ForgeButton").disabled)


func test_an_additive_changes_the_chance_line() -> void:
	start_with_forge([["ingot_copper", 10]], [["bone_dust", 3]])
	var grids := _build_grids()
	var content := _open_forge(grids)
	_recipe_button(content, "Kupferhut").pressed.emit()

	var additive_row := content.get_node("%AdditiveRow") as HBoxContainer
	var bone_button: Button = null
	for additive_child in additive_row.get_children():
		if additive_child is Button and (additive_child as Button).text.begins_with("Knochenstaub"):
			bone_button = additive_child
	bone_button.pressed.emit()

	var chance_text := (content.get_node("%ChanceLabel") as RichTextLabel).get_parsed_text()
	assert_eq(
		chance_text, "Normal 45 % · Gut 35 % · Erlesen 15 % · Meisterwerk 4,5 % · Kunstwerk 0,5 %"
	)


func test_an_additive_that_is_not_there_cannot_be_chosen() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)

	var additive_row := content.get_node("%AdditiveRow") as HBoxContainer
	for additive_child in additive_row.get_children():
		if additive_child is Button and (additive_child as Button).text.begins_with("Knochenstaub"):
			assert_true((additive_child as Button).disabled)


func test_the_fill_button_takes_the_ingots_from_the_storage() -> void:
	start_with_forge([], [], {"ingot_copper": 12})
	var grids := _build_grids()
	var content := _open_forge(grids)

	_button(content, "FillButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "12 Barren eingefüllt")
	assert_eq(SmelterFixture.count_in(GameState.save_data.holdings, INPUT, "ingot_copper"), 12)


func test_forging_makes_the_piece_and_the_xp_and_the_toast() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)
	_recipe_button(content, "Kupferhut").pressed.emit()

	_button(content, "ForgeButton").pressed.emit()

	var holdings := GameState.save_data.holdings
	assert_eq(SmelterFixture.count_in(holdings, INPUT, "ingot_copper"), 7)
	assert_eq(holdings.get_container_entries(OUTPUT).size(), 1)
	assert_eq(GameState.save_data.skills.smithing.xp, 30)
	assert_string_contains(_manager(grids).get_toast().get_message(), "Kupferhut")
	assert_false(_button(content, "EmptyButton").disabled)


func test_the_forge_button_is_off_when_the_ingots_are_not_enough() -> void:
	start_with_forge([["ingot_copper", 2]])
	var grids := _build_grids()
	var content := _open_forge(grids)

	_recipe_button(content, "Kupferhut").pressed.emit()

	assert_true(_button(content, "ForgeButton").disabled)


func test_the_empty_button_moves_the_piece_into_the_storage() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)
	_recipe_button(content, "Kupferhut").pressed.emit()
	_button(content, "ForgeButton").pressed.emit()

	_button(content, "EmptyButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "1 Stück ins Lager")
	assert_eq(GameState.save_data.holdings.get_container_entries(OUTPUT).size(), 0)
	assert_eq(GameState.save_data.holdings.find_container_id("crafted-0"), ContainerIds.STORAGE)
	assert_true(_button(content, "EmptyButton").disabled)

extends BagUiTestCase

# Neu (PRD Inventar 5.5): Die Juwelier-Station als Item im Lager. Doppelklick öffnet ihr Fenster mit
# Rezeptauswahl, zwei Fächern, Chancenzeile und drei Knöpfen. Spielstand: die Station "jeweler-1" im
# Lager bei 6,2 (3 x 3), dazu `start_with_jeweler`.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "jeweler-1"
const INPUT: String = "jeweler-1/ingots"
const OUTPUT: String = "jeweler-1/output"
const RING: String = "craft_copper_ring"
const FRAME: String = "craft_copper_bar_frame"


func start_with_jeweler(
	ingots: Array = [], loose: Dictionary[String, int] = {}, level: int = 1
) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_jeweler", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	holdings = holdings.with_container_entries(INPUT, _stacks("in", ingots))
	holdings = SaveFixture.holdings_with(loose, game_content, holdings)
	var level_xp := game_content.get_level_curve(Skills.SkillType.JEWELCRAFTING).xp_to_reach_level(
		level
	)
	var skills := base.skills.with_progress(
		Skills.SkillType.JEWELCRAFTING, SkillProgress.create(level, level_xp)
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


func _open_jeweler(grids: InventoryGrids) -> JewelerWindowContent:
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var window := _manager(grids).get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as JewelerWindowContent


func _button(content: JewelerWindowContent, button_name: String) -> Button:
	return content.get_node("%" + button_name) as Button


func _picker(content: JewelerWindowContent) -> RecipePicker:
	return content.get_recipe_picker()


func _recipe_summary(content: JewelerWindowContent) -> RecipeInfo:
	return content.get_node("%Summary") as RecipeInfo


func _open_picker(content: JewelerWindowContent) -> RecipePicker:
	_button(content, "PickRecipeButton").pressed.emit()
	return _picker(content)


## Öffnet die Rezeptübersicht und wählt die Karte dieses Rezepts.
func _choose_recipe(content: JewelerWindowContent, recipe_id: String) -> void:
	for card in _open_picker(content).get_cards():
		if card.get_recipe_id() == recipe_id:
			card.choose()
			return
	fail_test("Keine Karte für %s" % recipe_id)


func _label_text(content: JewelerWindowContent, node_name: String) -> String:
	return (content.get_node("%" + node_name) as Label).text


func test_the_station_opens_a_window_with_two_compartments() -> void:
	start_with_jeweler()
	var grids := _build_grids()

	var content := _open_jeweler(grids)

	assert_eq(_manager(grids).get_open_window(StringName(STATION)).get_title(), "Juwelier")
	var container_ids: Array[String] = []
	for compartment_board in content.get_boards():
		container_ids.append(compartment_board.get_container_id())
	assert_eq(container_ids, [INPUT, OUTPUT] as Array[String])


func test_the_picker_lists_jewelry_first_and_then_the_frame_groups() -> void:
	start_with_jeweler()
	var grids := _build_grids()
	var content := _open_jeweler(grids)

	var picker := _open_picker(content)

	assert_eq(
		picker.get_group_titles(),
		["SCHMUCK", "Groß".to_upper(), "KLEIN", "MEHRFACH"] as Array[String]
	)
	assert_eq(picker.get_cards().size(), GameState.game_content.jewelcrafting_recipes.size())


func test_a_recipe_above_the_level_is_a_locked_card() -> void:
	start_with_jeweler()
	var grids := _build_grids()
	var content := _open_jeweler(grids)

	for card in _open_picker(content).get_cards():
		if card.get_recipe_id() == FRAME:
			assert_false(card.is_choosable())
		if card.get_recipe_id() == RING:
			assert_true(card.is_choosable())


func test_the_first_craftable_recipe_is_chosen_at_first() -> void:
	# PRD GUI-Untermenüs P6: statt "Wähle ein Rezept." ist das erste herstellbare Rezept gewählt.
	start_with_jeweler([["ingot_copper", 10]])
	var grids := _build_grids()

	var content := _open_jeweler(grids)

	assert_eq(_recipe_summary(content).get_title_text(), "Kupferring")
	assert_false(_button(content, "CraftButton").disabled)


func test_choosing_jewelry_shows_it_and_the_chances() -> void:
	start_with_jeweler([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_jeweler(grids)

	_choose_recipe(content, RING)

	assert_false(_picker(content).visible)
	assert_eq(_recipe_summary(content).get_title_text(), "Kupferring")
	assert_eq(_label_text(content, "InfoLabel"), "Beim Juwelier: 10 Barren")
	assert_true((content.get_node("%QualityLabel") as Control).visible)
	assert_false(_button(content, "CraftButton").disabled)


func test_choosing_a_frame_shows_no_chances() -> void:
	start_with_jeweler([["ingot_copper", 20]], {}, 5)
	var grids := _build_grids()
	var content := _open_jeweler(grids)

	_choose_recipe(content, FRAME)

	assert_eq(_recipe_summary(content).get_title_text(), "Riegel")
	assert_false((content.get_node("%QualityLabel") as Control).visible)


func test_the_fill_button_takes_the_ingots_from_the_storage() -> void:
	start_with_jeweler([], {"ingot_copper": 12})
	var grids := _build_grids()
	var content := _open_jeweler(grids)

	_button(content, "FillButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "12 Barren eingefüllt")
	assert_eq(SmelterFixture.count_in(GameState.save_data.holdings, INPUT, "ingot_copper"), 12)


func test_crafting_makes_the_piece_the_xp_and_the_toast() -> void:
	start_with_jeweler([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_jeweler(grids)
	_choose_recipe(content, RING)

	_button(content, "CraftButton").pressed.emit()

	var holdings := GameState.save_data.holdings
	assert_eq(SmelterFixture.count_in(holdings, INPUT, "ingot_copper"), 8)
	assert_eq(holdings.get_container_entries(OUTPUT).size(), 1)
	assert_eq(GameState.save_data.skills.jewelcrafting.xp, 10)
	assert_string_contains(_manager(grids).get_toast().get_message(), "Kupferring")
	assert_false(_button(content, "EmptyButton").disabled)


func test_the_craft_button_is_off_when_the_ingots_are_not_enough() -> void:
	start_with_jeweler([["ingot_copper", 1]])
	var grids := _build_grids()
	var content := _open_jeweler(grids)

	_choose_recipe(content, RING)

	assert_true(_button(content, "CraftButton").disabled)


func test_the_empty_button_moves_the_piece_into_the_storage() -> void:
	start_with_jeweler([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_jeweler(grids)
	_choose_recipe(content, RING)
	_button(content, "CraftButton").pressed.emit()

	_button(content, "EmptyButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "1 Stück ins Lager")
	assert_eq(GameState.save_data.holdings.get_container_entries(OUTPUT).size(), 0)
	assert_eq(GameState.save_data.holdings.find_container_id("crafted-0"), ContainerIds.STORAGE)
	assert_true(_button(content, "EmptyButton").disabled)


func test_the_info_button_shows_tiers_artwork_effects_and_the_chances_of_the_recipe() -> void:
	# PRD Crafting-Qualität 7.1, Wunsch von Daniel (14.11.2026): Das "i" der Station zeigt die
	# Qualitätsstufen und die Kunstwerk-Effekte; mit gewähltem Schmuck-Rezept auch seine Chancen.
	# Seit PRD GUI-Untermenüs P6 ist der Kupferring vorgewählt; ein Rahmen hat keinen
	# Qualitätswurf, mit ihm zeigt die Box nur die Zuschläge.
	start_with_jeweler()
	var content := _open_jeweler(_build_grids())
	var button := content.get_node("ButtonRow/QualityInfoButton") as InfoButton
	_choose_recipe(content, "craft_copper_setting_frame")

	assert_eq(button.text, "i")
	var without_recipe := button.tooltip_factory.call() as QualityInfoBox
	add_child_autofree(without_recipe)
	assert_eq(without_recipe.get_tier_rows().size(), 5)
	assert_eq(without_recipe.get_tier_rows()[0].size(), 2, "ohne Rezept nur die Zuschläge")
	_choose_recipe(content, RING)
	var with_recipe := button.tooltip_factory.call() as QualityInfoBox
	add_child_autofree(with_recipe)
	assert_eq(with_recipe.get_tier_rows()[0].size(), 3, "mit Chance")
	button.pressed.emit()
	assert_true(content.get_quality_info_popup().visible)


func test_a_crafted_frame_names_its_type_in_the_toast() -> void:
	# PRD_Rahmen_Umrandung, Etappe 1: Der Juwelier würfelt den Typ und nennt ihn.
	start_with_jeweler([["ingot_copper", 20]])
	var grids := _build_grids()
	var content := _open_jeweler(grids)
	_choose_recipe(content, "craft_copper_wedge_frame")

	_button(content, "CraftButton").pressed.emit()

	var type_id: String = GameState.save_data.meta_progression.frame_types.get("crafted-0", "")
	var type_name := GameState.game_content.frame_types.get_type(type_id).display_name
	assert_eq(
		_manager(grids).get_toast().get_message(),
		"Kupferner Keilrahmen hergestellt – Typ: %s" % type_name
	)


func test_the_info_tooltip_fits_on_the_screen_and_the_window_keeps_the_frame_rules() -> void:
	# Fehler 01.12.: Effekte und Rahmen-Typen mit Erklärung machten den Tooltip über 1700 Pixel hoch.
	# Der Tooltip nennt die Effekte nur mit Name; Erklärungen und Rahmen zeigt das Fenster.
	start_with_jeweler()
	var content := _open_jeweler(_build_grids())
	var button := content.get_node("ButtonRow/QualityInfoButton") as InfoButton

	var tooltip := button._make_custom_tooltip("") as QualityInfoBox
	add_child_autofree(tooltip)
	assert_lt(tooltip.get_combined_minimum_size().y, 1000.0)
	assert_eq(tooltip.get_frame_type_entries().size(), 0, "die Rahmen stehen im Fenster")

	button.pressed.emit()
	var window_box := content.get_quality_info_popup().get_child(0).get_child(0) as QualityInfoBox
	assert_ne(window_box.get_frame_rules_text(), "")

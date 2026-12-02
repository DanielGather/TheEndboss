extends BagUiTestCase

# Neu (PRD Inventar 5.3, Akzeptanzkriterium 17): Die Schmiede als Item im Lager. Doppelklick öffnet
# ihr Fenster mit Rezeptliste, drei Fächern, Chancenzeile, Zusatz-Wahl und drei Knöpfen. Spielstand:
# die Schmiede "forge-1" im Lager bei 6,2 (3 x 3), dazu `start_with_forge`.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "forge-1"
const INPUT: String = "forge-1/ingots"
const OUTPUT: String = "forge-1/output"
const HAT_RECIPE: String = "craft_iron_hat"


func start_with_forge(
	ingots: Array = [], additive: Array = [], loose: Dictionary[String, int] = {}, level: int = 1
) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_forge", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	holdings = holdings.with_container_entries(INPUT, _stacks("in", ingots))
	# PRD Essenzen 4: Zusätze liegen lose im Lager.
	var all_loose: Dictionary[String, int] = loose.duplicate()
	for additive_stack: Array in additive:
		all_loose[additive_stack[0]] = all_loose.get(additive_stack[0], 0) + int(additive_stack[1])
	holdings = SaveFixture.holdings_with(all_loose, game_content, holdings)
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


func _picker(content: ForgeWindowContent) -> RecipePicker:
	return content.get_recipe_picker()


func _summary_title(content: ForgeWindowContent) -> String:
	return (content.get_node("%Summary") as RecipeInfo).get_title_text()


func _open_picker(content: ForgeWindowContent) -> RecipePicker:
	_button(content, "PickRecipeButton").pressed.emit()
	return _picker(content)


## Öffnet die Rezeptübersicht und wählt die Karte dieses Rezepts.
func _choose_recipe(content: ForgeWindowContent, recipe_id: String) -> void:
	for card in _open_picker(content).get_cards():
		if card.get_recipe_id() == recipe_id:
			card.choose()
			return
	fail_test("Keine Karte für %s" % recipe_id)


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
	assert_eq(container_ids, [INPUT, OUTPUT] as Array[String], "kein Zusatzfach mehr")


func test_the_picker_lists_all_recipes_as_cards_grouped_by_ingot() -> void:
	start_with_forge()
	var grids := _build_grids()
	var content := _open_forge(grids)

	var picker := _open_picker(content)

	assert_true(picker.visible)
	assert_eq(picker.get_cards().size(), GameState.game_content.smithing_recipes.size())
	assert_eq(picker.get_group_titles()[0], "KUPFERBARREN")
	var hat_card: RecipeCard = null
	for card in picker.get_cards():
		if card.get_recipe_id() == HAT_RECIPE:
			hat_card = card
	assert_true(hat_card.is_choosable())


func test_a_recipe_above_the_level_is_a_locked_card() -> void:
	start_with_forge()
	var grids := _build_grids()
	var content := _open_forge(grids)

	var locked_count := 0
	for card in _open_picker(content).get_cards():
		if not card.is_choosable():
			locked_count += 1

	assert_eq(
		locked_count,
		(
			GameState
			. game_content
			. smithing_recipes
			. filter(func(recipe: SmithingRecipeDef) -> bool: return recipe.required_level > 1)
			. size()
		)
	)


func test_a_choice_closes_the_picker_and_shows_the_recipe() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)

	_choose_recipe(content, HAT_RECIPE)

	assert_false(_picker(content).visible)
	assert_eq(_summary_title(content), "Kupferhut")


func test_the_close_button_closes_the_picker_without_a_choice() -> void:
	start_with_forge()
	var grids := _build_grids()
	var content := _open_forge(grids)
	_open_picker(content)

	(_picker(content).get_node("%CloseButton") as Button).pressed.emit()

	assert_false(_picker(content).visible)
	assert_eq(_summary_title(content), "Kupferhut", "die Vorwahl bleibt")


func test_the_first_craftable_recipe_is_chosen_at_first() -> void:
	# Geändert (PRD GUI-Untermenüs P5): Früher war nichts gewählt ("Wähle ein Rezept.") und
	# "Schmieden" aus; jetzt ist das erste herstellbare Rezept vorgewählt.
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()

	var content := _open_forge(grids)

	assert_eq(_summary_title(content), "Kupferhut")
	assert_false(_button(content, "ForgeButton").disabled)


func test_choosing_a_recipe_shows_it_and_the_chances_without_an_additive() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)

	_choose_recipe(content, HAT_RECIPE)

	assert_eq(_summary_title(content), "Kupferhut")
	assert_eq((content.get_node("%InfoLabel") as Label).text, "In der Schmiede: 10 Barren")
	var chance_text := (content.get_node("%ChanceLabel") as RichTextLabel).get_parsed_text()
	assert_eq(chance_text, "Normal 75 % · Gut 20 % · Erlesen 5 %")
	assert_false(_button(content, "ForgeButton").disabled)


## Öffnet das Pop-up des Zusatzfelds und gibt seine Wahl-Knöpfe zurück (Text -> Knopf).
func _popup_buttons(content: ForgeWindowContent) -> Dictionary[String, Button]:
	_button(content, "AdditiveSlotButton").pressed.emit()
	var buttons: Dictionary[String, Button] = {}
	for found in content.get_additive_popup().find_children("*", "Button", true, false):
		buttons[(found as Button).text] = found as Button
	return buttons


func test_an_additive_changes_the_chance_line() -> void:
	start_with_forge([["ingot_copper", 10]], [["bone_dust", 3]])
	var grids := _build_grids()
	var content := _open_forge(grids)
	_choose_recipe(content, HAT_RECIPE)

	_popup_buttons(content)["Knochen (3)"].pressed.emit()

	var chance_text := (content.get_node("%ChanceLabel") as RichTextLabel).get_parsed_text()
	assert_eq(chance_text, "Normal 30 % · Gut 35 % · Erlesen 25 % · Meisterwerk 10 %")
	assert_eq(_button(content, "AdditiveSlotButton").text, "Knochen (3)")


func test_the_slot_shows_a_plus_and_the_popup_only_what_is_there() -> void:
	start_with_forge([["ingot_copper", 10]], [["essence_small", 2]])
	var grids := _build_grids()
	var content := _open_forge(grids)

	assert_eq(_button(content, "AdditiveSlotButton").text, "+ Zusatz wählen")
	var texts := _popup_buttons(content).keys()
	assert_eq(texts, ["Keiner", "Kleine Essenz (2)"])


func test_choosing_none_takes_the_additive_out() -> void:
	start_with_forge([["ingot_copper", 10]], [["bone_dust", 3]])
	var grids := _build_grids()
	var content := _open_forge(grids)
	_popup_buttons(content)["Knochen (3)"].pressed.emit()

	_popup_buttons(content)["Keiner"].pressed.emit()

	assert_eq(_button(content, "AdditiveSlotButton").text, "+ Zusatz wählen")


func test_forging_with_an_essence_uses_it_up_from_the_storage() -> void:
	start_with_forge([["ingot_copper", 10]], [["essence_large", 1]])
	var grids := _build_grids()
	var content := _open_forge(grids)
	_choose_recipe(content, HAT_RECIPE)
	_popup_buttons(content)["Große Essenz (1)"].pressed.emit()

	_button(content, "ForgeButton").pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("essence_large"), 0)
	assert_eq(_button(content, "AdditiveSlotButton").text, "+ Zusatz wählen", "aufgebraucht")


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
	_choose_recipe(content, HAT_RECIPE)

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

	_choose_recipe(content, HAT_RECIPE)

	assert_true(_button(content, "ForgeButton").disabled)


func test_the_empty_button_moves_the_piece_into_the_storage() -> void:
	start_with_forge([["ingot_copper", 10]])
	var grids := _build_grids()
	var content := _open_forge(grids)
	_choose_recipe(content, HAT_RECIPE)
	_button(content, "ForgeButton").pressed.emit()

	_button(content, "EmptyButton").pressed.emit()

	assert_eq(_manager(grids).get_toast().get_message(), "1 Stück ins Lager")
	assert_eq(GameState.save_data.holdings.get_container_entries(OUTPUT).size(), 0)
	assert_eq(GameState.save_data.holdings.find_container_id("crafted-0"), ContainerIds.STORAGE)
	assert_true(_button(content, "EmptyButton").disabled)


func test_the_info_button_shows_the_tiers_without_chances() -> void:
	# PRD Crafting-Qualität 7.1, Wunsch von Daniel (14.11.2026): Die Schmiede rechnet ihre Chancen
	# über die Zusätze (live im Fenster); das "i" zeigt Zuschläge und Kunstwerk-Effekte.
	start_with_forge()
	var content := _open_forge(_build_grids())
	var button := content.get_node("ButtonRow/QualityInfoButton") as InfoButton

	var box := button.tooltip_factory.call() as QualityInfoBox
	add_child_autofree(box)
	assert_eq(box.get_tier_rows().size(), 5)
	assert_eq(box.get_tier_rows()[4][0], "Kunstwerk")
	assert_eq(box.get_tier_rows()[0].size(), 2)
	button.pressed.emit()
	assert_true(content.get_quality_info_popup().visible)


func test_the_info_tooltip_fits_on_the_screen_and_the_window_keeps_the_explanations() -> void:
	# Fehler 01.12.: Alle Kunstwerk-Effekte mit Erklärung machten den Tooltip über 2000 Pixel hoch.
	# Der Tooltip zeigt die Effekte nur mit Name und Chance und sagt, dass ein Klick alles zeigt.
	start_with_forge()
	var content := _open_forge(_build_grids())
	var button := content.get_node("ButtonRow/QualityInfoButton") as InfoButton

	var tooltip := button._make_custom_tooltip("") as QualityInfoBox
	add_child_autofree(tooltip)
	assert_lt(tooltip.get_combined_minimum_size().y, 1000.0)
	assert_string_contains(tooltip.get_hint_texts()[-1], "Klick auf „i“")

	button.pressed.emit()
	var scroll := content.get_quality_info_popup().get_child(0)
	var window_box := scroll.get_child(0) as QualityInfoBox
	assert_gt(window_box.get_combined_minimum_size().y, 1000.0, "mit allen Erklärungen")

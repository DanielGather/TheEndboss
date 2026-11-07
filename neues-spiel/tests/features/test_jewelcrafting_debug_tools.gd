extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 8, Etappe 3): Die Dev-Werkzeuge im Juwelier-Fenster
# (nur Debug-Build): "Nächste Qualität erzwingen" (Auswahl der Stufe, bei Kunstwerk des Effekts),
# "1.000x würfeln" (Verteilung in Meldung und Konsole, ohne Material und ohne Speichern) und der
# Mitleids-Zähler mit Zurücksetzen.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const TIER := ItemQuality.Tier


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _tools(panel: JewelcraftingPanel) -> JewelcraftingDebugTools:
	var found := panel.find_children("*", "JewelcraftingDebugTools", true, false)
	assert_eq(found.size(), 1, "genau ein Dev-Bereich im Fenster")
	return found[0] as JewelcraftingDebugTools


func _character(inventory: Dictionary[String, int]) -> SaveData:
	return new_character_with_inventory(inventory)


func _node(tools: JewelcraftingDebugTools, node_name: String) -> Control:
	return tools.get_node("%" + node_name) as Control


func _select_tier(tools: JewelcraftingDebugTools, tier: ItemQuality.Tier) -> void:
	var tier_option := _node(tools, "TierOption") as OptionButton
	tier_option.select(tier_option.get_item_index(tier))
	tier_option.item_selected.emit(tier_option.get_item_index(tier))


func _choose_recipe(panel: JewelcraftingPanel, recipe_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry and (child as RecipeListEntry).get_recipe_id() == recipe_id:
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()
			return
	fail_test("kein Eintrag für %s" % recipe_id)


func test_the_tools_are_only_available_in_a_debug_build() -> void:
	assert_true(JewelcraftingDebugTools.is_available(true))
	assert_false(JewelcraftingDebugTools.is_available(false))


func test_the_panel_has_the_tools_in_this_debug_test_run() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))

	assert_not_null(_tools(panel))


func test_the_tier_list_has_all_five_tiers_with_their_names() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))
	var tier_option := _node(_tools(panel), "TierOption") as OptionButton

	var names: Array[String] = []
	for item_index in tier_option.item_count:
		names.append(tier_option.get_item_text(item_index))

	assert_eq(names, ["Normal", "Gut", "Erlesen", "Meisterwerk", "Kunstwerk"] as Array[String])


func test_the_effect_list_is_only_usable_for_an_artwork() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))
	var tools := _tools(panel)
	var effect_option := _node(tools, "EffectOption") as OptionButton

	assert_true(effect_option.disabled, "bei Normal ist kein Effekt wählbar")
	_select_tier(tools, TIER.ARTWORK)
	assert_false(effect_option.disabled)
	assert_eq(effect_option.item_count, 6, "die sechs Effekte des Pools")
	_select_tier(tools, TIER.GOOD)
	assert_true(effect_option.disabled)


func test_forcing_a_tier_marks_the_next_craft() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 2}))
	var tools := _tools(panel)
	_select_tier(tools, TIER.MASTERWORK)

	(_node(tools, "ForceButton") as Button).pressed.emit()
	GameState.craft_jewelcrafting_recipe("craft_copper_ring")

	var ring_id := ""
	for grid_entry in GameState.save_data.storage_grid:
		if grid_entry.item_id == "copper_ring":
			ring_id = grid_entry.instance_id
	assert_eq(GameState.save_data.item_qualities[ring_id], TIER.MASTERWORK)
	assert_string_contains((_node(tools, "MessageLabel") as Label).text, "Meisterwerk")


func test_forcing_an_artwork_uses_the_chosen_effect() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 2}))
	var tools := _tools(panel)
	_select_tier(tools, TIER.ARTWORK)
	var effect_option := _node(tools, "EffectOption") as OptionButton
	effect_option.select(effect_option.get_item_index(2))

	(_node(tools, "ForceButton") as Button).pressed.emit()
	GameState.craft_jewelcrafting_recipe("craft_copper_ring")

	assert_eq(GameState.save_data.item_artwork_effects.values(), ["spark_shield"])
	assert_eq(effect_option.get_item_text(effect_option.selected), "Funkenschild")


func test_rolling_1000_times_shows_the_distribution_and_changes_nothing() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 5}))
	_choose_recipe(panel, "craft_copper_ring")
	var tools := _tools(panel)
	var state_before := GameState.save_data

	(_node(tools, "RollButton") as Button).pressed.emit()

	var message := (_node(tools, "MessageLabel") as Label).text
	assert_string_contains(message, "1000")
	assert_string_contains(message, "Normal")
	assert_string_contains(message, "Gut")
	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0)


func test_rolling_without_a_chosen_piece_of_jewelry_says_so() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))
	var tools := _tools(panel)

	(_node(tools, "RollButton") as Button).pressed.emit()
	assert_string_contains((_node(tools, "MessageLabel") as Label).text, "Schmuckstück")

	_choose_recipe(panel, "craft_copper_wedge_frame")
	(_node(tools, "RollButton") as Button).pressed.emit()
	assert_string_contains((_node(tools, "MessageLabel") as Label).text, "Schmuckstück")


func test_the_pity_counter_is_shown_and_can_be_reset() -> void:
	var panel := _build_panel()
	start_game_with(_character({"ingot_copper": 2}))
	var tools := _tools(panel)
	_select_tier(tools, TIER.GOOD)
	(_node(tools, "ForceButton") as Button).pressed.emit()
	GameState.craft_jewelcrafting_recipe("craft_copper_ring")

	assert_eq((_node(tools, "PityLabel") as Label).text, "Mitleid: 1 / 30")

	(_node(tools, "ResetPityButton") as Button).pressed.emit()

	assert_eq((_node(tools, "PityLabel") as Label).text, "Mitleid: 0 / 30")
	assert_eq(GameState.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 0)


func test_the_tools_open_in_a_popup_and_do_not_change_the_layout() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))
	var tools := _tools(panel)

	(_node(tools, "ToggleButton") as Button).pressed.emit()
	var popup := tools.find_children("*", "PopupPanel", true, false)[0] as PopupPanel
	assert_true(popup.visible, "der Knopf öffnet die Werkzeuge")

	(_node(tools, "ToggleButton") as Button).pressed.emit()
	assert_false(popup.visible, "ein zweiter Klick schließt sie")
	assert_lt(tools.get_combined_minimum_size().y, 60.0, "nur der Knopf liegt im Layout")

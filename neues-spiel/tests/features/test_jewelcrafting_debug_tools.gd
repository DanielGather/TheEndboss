extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 8, Etappe 3): Die Dev-Werkzeuge im Juwelier-Fenster
# (nur Debug-Build): "Nächste Qualität erzwingen" (Auswahl der Stufe, bei Kunstwerk des Effekts),
# "1.000x würfeln" (Verteilung in Meldung und Konsole, ohne Material und ohne Speichern) und der
# Mitleids-Zähler mit Zurücksetzen. Seit dem Abbau des Schmucks (06.12.2026) gibt es kein Rezept mit
# Qualitätswurf mehr: Geprüft wird, was die Werkzeuge selbst tun, nicht mehr das gefertigte Stück.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const TIER := ItemQuality.Tier


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _tools(panel: JewelcraftingPanel) -> JewelcraftingDebugTools:
	var found := panel.find_children("*", "JewelcraftingDebugTools", true, false)
	assert_eq(found.size(), 1, "genau ein Dev-Bereich im Fenster")
	return found[0] as JewelcraftingDebugTools


func _character(inventory: Dictionary[String, int], pity_counter: int = 0) -> SaveData:
	var pity: Dictionary[Skills.SkillType, int] = {}
	if pity_counter > 0:
		pity[Skills.SkillType.JEWELCRAFTING] = pity_counter
	return new_character_with_inventory(inventory).with_quality_data(
		{} as Dictionary[String, int], {} as Dictionary[String, String], pity
	)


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


func test_forcing_a_tier_notes_it_for_the_next_craft() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))
	var tools := _tools(panel)
	_select_tier(tools, TIER.MASTERWORK)

	(_node(tools, "ForceButton") as Button).pressed.emit()

	assert_true(GameState.has_forced_quality())
	assert_string_contains((_node(tools, "MessageLabel") as Label).text, "Meisterwerk")


func test_forcing_an_artwork_takes_the_chosen_effect() -> void:
	var panel := _build_panel()
	start_game_with(_character({}))
	var tools := _tools(panel)
	_select_tier(tools, TIER.ARTWORK)
	var effect_option := _node(tools, "EffectOption") as OptionButton
	effect_option.select(effect_option.get_item_index(2))

	(_node(tools, "ForceButton") as Button).pressed.emit()

	assert_true(GameState.has_forced_quality(), "mit Effekt ist das Kunstwerk gültig")
	assert_eq(effect_option.get_item_text(effect_option.selected), "Funkenschild")
	assert_string_contains((_node(tools, "MessageLabel") as Label).text, "Kunstwerk")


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
	start_game_with(_character({}, 1))
	var tools := _tools(panel)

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

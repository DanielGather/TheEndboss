extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.1, Etappe 5): Das "i" im Juwelier-Fenster zeigt beim
# Darüberfahren die Infobox als Tooltip, ein Klick öffnet sie als Fenster. Die Chancen gehören zum
# gewählten Rezept (Kupferring, Level 1, Juwelier-Level 1: Meisterwerk 3 %); ohne Auswahl stehen
# nur die Boni da.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _select(panel: JewelcraftingPanel, recipe_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry and (child as RecipeListEntry).get_recipe_id() == recipe_id:
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()


func _info_button(panel: JewelcraftingPanel) -> InfoButton:
	return panel.get_node("%InfoButton") as InfoButton


func _tooltip_box(panel: JewelcraftingPanel) -> QualityInfoBox:
	var tooltip: Control = _info_button(panel).tooltip_factory.call()
	return add_child_autofree(tooltip) as QualityInfoBox


func _masterwork_cell(box: QualityInfoBox) -> Array:
	return box.get_tier_rows()[3] as Array


func test_the_info_button_has_its_text_from_the_config() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	assert_eq(_info_button(panel).text, "i")
	assert_eq(_info_button(panel).tooltip_text, "Qualität und Kunstwerk-Effekte")


func test_the_tooltip_shows_the_chances_of_the_chosen_ring() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))
	_select(panel, "craft_copper_ring")

	var box := _tooltip_box(panel)

	assert_eq(_masterwork_cell(box), ["Meisterwerk", "+20 %", "3 %"])


func test_the_tooltip_without_a_choice_shows_only_the_bonuses() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	var box := _tooltip_box(panel)

	assert_eq(_masterwork_cell(box), ["Meisterwerk", "+20 %"])


func test_a_frame_recipe_also_shows_only_the_bonuses() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))
	_select(panel, "craft_copper_setting_frame")

	var box := _tooltip_box(panel)

	assert_eq(_masterwork_cell(box), ["Meisterwerk", "+20 %"])


func test_clicking_the_button_opens_the_box_in_a_window() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))
	_select(panel, "craft_copper_ring")

	_info_button(panel).pressed.emit()

	var popup := panel.get_info_popup()
	assert_not_null(popup)
	assert_true(popup.visible)
	var box := popup.get_child(0) as QualityInfoBox
	assert_eq(_masterwork_cell(box), ["Meisterwerk", "+20 %", "3 %"])


func test_the_window_shows_the_pity_counter_of_the_skill() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	_select(panel, "craft_copper_ring")
	GameState.debug_force_next_quality(ItemQuality.Tier.NORMAL, "")
	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()

	_info_button(panel).pressed.emit()

	var box := panel.get_info_popup().get_child(0) as QualityInfoBox
	assert_has(box.get_hint_texts(), "Garantiert Meisterwerk in 29 Herstellung(en).")

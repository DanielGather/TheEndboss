extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.1, Etappe 5): Das "i" im Juwelier-Fenster hat keinen
# Tooltip; ein Klick öffnet die Infobox als großes Fenster. Chancen gehören zu einem Rezept mit
# Qualitätswurf; seit dem Abbau des Schmucks (06.12.2026) gibt es nur noch Rahmen, also stehen mit
# und ohne Auswahl nur die Boni da. Mitleid: die 30. Herstellung ist mindestens ein Meisterwerk.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _select(panel: JewelcraftingPanel, recipe_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry and (child as RecipeListEntry).get_recipe_id() == recipe_id:
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()


func _info_button(panel: JewelcraftingPanel) -> InfoButton:
	return panel.get_node("%InfoButton") as InfoButton


func _popup_box(panel: JewelcraftingPanel) -> QualityInfoBox:
	_info_button(panel).pressed.emit()
	return panel.get_info_popup().get_child(0).get_child(0) as QualityInfoBox


func _masterwork_cell(box: QualityInfoBox) -> Array:
	return box.get_tier_rows()[3] as Array


func test_the_info_button_has_its_text_and_no_tooltip() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	assert_eq(_info_button(panel).text, "i")
	assert_eq(_info_button(panel).tooltip_text, "")


func test_the_window_without_a_choice_shows_only_the_bonuses() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	assert_eq(_masterwork_cell(_popup_box(panel)), ["Meisterwerk", "+20 %"])


func test_a_frame_recipe_also_shows_only_the_bonuses() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))
	_select(panel, "craft_copper_setting_frame")

	assert_eq(_masterwork_cell(_popup_box(panel)), ["Meisterwerk", "+20 %"])


func test_clicking_the_button_opens_a_large_window() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	_info_button(panel).pressed.emit()

	var popup := panel.get_info_popup()
	assert_true(popup.visible)
	assert_gte(GameState.game_content.quality_config.info_popup_screen_ratio, 0.8)


func test_the_window_shows_the_pity_counter_of_the_skill() -> void:
	var panel := _build_panel()
	var pity: Dictionary[Skills.SkillType, int] = {Skills.SkillType.JEWELCRAFTING: 1}
	start_game_with(
		new_character_with_inventory({}).with_quality_data(
			{} as Dictionary[String, int], {} as Dictionary[String, String], pity
		)
	)

	var box := _popup_box(panel)

	assert_has(box.get_hint_texts(), "Garantiert Meisterwerk in 29 Herstellungen.")


func test_the_window_has_an_opaque_background() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	_info_button(panel).pressed.emit()

	var style := panel.get_info_popup().get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(style.bg_color.a, 1.0)

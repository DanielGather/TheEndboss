extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.2, Etappe 5): Unter dem Herstellen-Knopf steht bei
# Schmuck die Kurzzeile mit den Chancen und dem Mitleids-Stand, bei Rahmen nichts. Ein neuer
# Charakter hat Juwelier-Level 1, der Kupferring braucht Level 1: Abstand 0, Meisterwerk 3 %,
# Kunstwerk 0,1 %, Mitleid in 30.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const TIER := ItemQuality.Tier


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _select(panel: JewelcraftingPanel, recipe_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry and (child as RecipeListEntry).get_recipe_id() == recipe_id:
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()


func _quality_line(panel: JewelcraftingPanel) -> Label:
	return (panel.get_node("%Detail") as Node).get_node("%QualityLineLabel") as Label


func test_a_ring_shows_the_chances_and_the_pity_countdown() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))

	_select(panel, "craft_copper_ring")

	assert_true(_quality_line(panel).visible)
	assert_eq(
		_quality_line(panel).text,
		"Meisterwerk 3 % · Kunstwerk 0,1 % · garantiert Meisterwerk in 30"
	)


func test_a_frame_has_no_quality_line() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 10}))

	_select(panel, "craft_copper_setting_frame")

	assert_false(_quality_line(panel).visible)


func test_the_pity_countdown_follows_each_craft() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	_select(panel, "craft_copper_ring")
	GameState.debug_force_next_quality(TIER.NORMAL, "")

	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()

	assert_string_contains(_quality_line(panel).text, "garantiert Meisterwerk in 29")


func test_a_masterwork_resets_the_pity_countdown() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 4}))
	_select(panel, "craft_copper_ring")
	GameState.debug_force_next_quality(TIER.NORMAL, "")
	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()
	GameState.debug_force_next_quality(TIER.MASTERWORK, "")

	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()

	assert_string_contains(_quality_line(panel).text, "garantiert Meisterwerk in 30")

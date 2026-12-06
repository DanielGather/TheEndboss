extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.2, Etappe 5): Die Kurzzeile mit den Chancen und dem
# Mitleids-Stand unter dem Herstellen-Knopf gehört zu Rezepten mit Qualitätswurf; bei einem Rahmen
# steht nichts. (Seit dem Abbau des Schmucks am 06.12.2026 stellt der Juwelier nur Rahmen her.)

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _select(panel: JewelcraftingPanel, recipe_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry and (child as RecipeListEntry).get_recipe_id() == recipe_id:
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()


func _quality_line(panel: JewelcraftingPanel) -> Label:
	return (panel.get_node("%Detail") as Node).get_node("%QualityLineLabel") as Label


func test_a_frame_has_no_quality_line() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 10}))

	_select(panel, "craft_copper_setting_frame")

	assert_false(_quality_line(panel).visible)

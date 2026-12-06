extends UiStateTestCase

# Neu, ohne TS-Vorlage (Wunsch von Daniel, Etappe 4): Ein Rahmen bekommt keine Qualität; die
# Meldung nach dem Herstellen nennt deshalb keine, auch wenn eine erzwungen ist. (Die Meldungen mit
# Qualität galten dem Schmuck, den der Juwelier seit dem 06.12.2026 nicht mehr herstellt.)

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const TIER := ItemQuality.Tier


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _craft_as_player(panel: JewelcraftingPanel, recipe_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry and (child as RecipeListEntry).get_recipe_id() == recipe_id:
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()
	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()


func _feedback(panel: JewelcraftingPanel) -> Label:
	return (panel.get_node("%Detail") as Node).get_node("%FeedbackLabel") as Label


func test_a_frame_keeps_the_plain_message() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 10}))
	GameState.debug_force_next_quality(TIER.ARTWORK, "twin_fire")

	_craft_as_player(panel, "craft_copper_setting_frame")

	assert_eq(_feedback(panel).text, "Fassung hergestellt, +25 XP.")

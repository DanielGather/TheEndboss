extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.3, Etappe 5): Herstell-Moment. Das Pop-up für ein
# Kunstwerk und das Aufblitzen des Symbols galten dem Schmuck, den der Juwelier seit dem 06.12.2026
# nicht mehr herstellt. Ein Rahmen bekommt keine Qualität und bleibt still, auch mit erzwungener.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const TIER := ItemQuality.Tier


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _header_color(panel: JewelcraftingPanel) -> Color:
	return (panel.get_node("%Detail") as JewelcraftingRecipeDetail).get_icon_modulate()


func test_a_frame_never_flashes_or_pops_up() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 10}))
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if (
			child is RecipeListEntry
			and (child as RecipeListEntry).get_recipe_id() == "craft_copper_setting_frame"
		):
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()
	GameState.debug_force_next_quality(TIER.ARTWORK, "twin_fire")

	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()

	assert_null(panel.get_artwork_popup())
	assert_eq(_header_color(panel), Color.WHITE)

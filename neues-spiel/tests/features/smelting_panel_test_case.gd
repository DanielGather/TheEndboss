class_name SmeltingPanelTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests des Schmelz-Panels (siehe `test_smelting_panel.gd` und
## `test_smelting_panel_crafting.gd`): das Panel bauen und die Bausteine darin finden.

const SmeltingPanelScene = preload("res://src/features/smelting/smelting_panel.tscn")


func build_panel() -> SmeltingPanel:
	return add_child_autofree(SmeltingPanelScene.instantiate()) as SmeltingPanel


## Bucht die Krypta bis zu dieser Stufe als geschafft (wie nach einem Lauf): Das schaltet Eisen
## frei.
func clear_crypt(tier: int = 1) -> void:
	GameState.record_dungeon_result(game_content.dungeon.get_dungeon("crypt"), tier, true)
	repository.saved_documents.clear()


func list_of(panel: SmeltingPanel) -> RecipeList:
	return panel.get_node("%RecipeList") as RecipeList


func detail_of(panel: SmeltingPanel) -> SmeltingRecipeDetail:
	return panel.get_node("%Detail") as SmeltingRecipeDetail


func choose(panel: SmeltingPanel, recipe_id: String) -> void:
	for entry_node in list_of(panel).get_children():
		var entry := entry_node as RecipeListEntry
		if entry.get_recipe_id() == recipe_id:
			(entry.get_node("%Frame") as Button).pressed.emit()
			return
	fail_test("kein Listeneintrag für %s" % recipe_id)


func craft_button_of(panel: SmeltingPanel) -> Button:
	return detail_of(panel).get_node("%CraftButton") as Button


func feedback_text_of(panel: SmeltingPanel) -> String:
	return (detail_of(panel).get_node("%FeedbackLabel") as Label).text


func detail_header_text(panel: SmeltingPanel, node_name: String) -> String:
	return (detail_of(panel).get_node("%Header").get_node("%" + node_name) as Label).text

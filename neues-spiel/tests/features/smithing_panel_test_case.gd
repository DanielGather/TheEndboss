class_name SmithingPanelTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests des Schmiede-Panels (siehe `test_smithing_panel.gd`,
## `test_smithing_panel_messages.gd` und `test_smithing_panel_crafting.gd`): das Panel bauen und die
## Bausteine darin finden.

const SmithingPanelScene = preload("res://src/features/smithing/smithing_panel.tscn")


func build_panel() -> SmithingPanel:
	return add_child_autofree(SmithingPanelScene.instantiate()) as SmithingPanel


func badge_text(panel: SmithingPanel, node_name: String) -> String:
	return (panel.get_node("%SkillBadge").get_node("%" + node_name) as Label).text


func list_of(panel: SmithingPanel) -> RecipeList:
	return panel.get_node("%RecipeList") as RecipeList


func detail_of(panel: SmithingPanel) -> SmithingRecipeDetail:
	return panel.get_node("%Detail") as SmithingRecipeDetail


func choose(panel: SmithingPanel, recipe_id: String) -> void:
	for entry_node in list_of(panel).get_children():
		var entry := entry_node as RecipeListEntry
		if entry.get_recipe_id() == recipe_id:
			(entry.get_node("%Frame") as Button).pressed.emit()
			return
	fail_test("kein Listeneintrag für %s" % recipe_id)


func craft_button_of(panel: SmithingPanel) -> Button:
	return detail_of(panel).get_node("%CraftButton") as Button


func blocked_text_of(panel: SmithingPanel) -> String:
	return (detail_of(panel).get_node("%BlockedLabel") as Label).text


func feedback_text_of(panel: SmithingPanel) -> String:
	return (detail_of(panel).get_node("%FeedbackLabel") as Label).text


func detail_header_text(panel: SmithingPanel, node_name: String) -> String:
	return (detail_of(panel).get_node("%Header").get_node("%" + node_name) as Label).text


## Ein neuer Charakter (Starter-Items im Lager) mit diesem Schmiede-Stand (Level, XP).
func new_character_with_smithing(
	level: int, xp: int, inventory: Dictionary[String, int]
) -> SaveData:
	var skills := SkillSet.create(SkillProgress.create_initial(), SkillProgress.create(level, xp))
	return new_character_with_inventory(inventory).with_skills(skills)


## Ein Charakter, dessen Lager bis zum Rand mit Ringen (eine Zelle) gefüllt ist: Es passt kein
## weiteres Stück hinein. Die Zellen in `free_cells` bleiben frei (Spalte, Zeile); der Ring
## "filler-<Spalte>-<Zeile>" liegt auf jeder anderen Zelle.
func new_character_with_full_storage(
	inventory: Dictionary[String, int], free_cells: Array[Vector2i] = []
) -> SaveData:
	var storage_size := game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			if free_cells.has(Vector2i(column, row)):
				continue
			full_storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return new_character_with_inventory(inventory).with_storage_grid(full_storage)

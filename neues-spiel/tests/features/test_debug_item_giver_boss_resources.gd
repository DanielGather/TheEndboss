extends UiStateTestCase

# Item-Umbau Teil 3, Etappe 8 (PRD Boss-Ressourcen und Unikate 7): Das Debug-Fenster gibt jede
# Ressource der Schritte mit Boss-Ressource (ein Knopf „+10 …“ je stapelbarem Item), auch eine, die
# später dazukommt. Eigene Datei, weil `test_debug_item_giver.gd` bei 20 Tests steht (gdlint).

const DebugItemGiverScene = preload("res://src/features/debug/debug_item_giver.tscn")


func test_every_boss_resource_of_the_workbench_has_a_button() -> void:
	var giver := add_child_autofree(DebugItemGiverScene.instantiate()) as DebugItemGiver
	var texts: Array[String] = []
	for button in giver.get_node("%ButtonGrid").get_children():
		texts.append((button as Button).text)

	var resources := ReforgeInfoBuilder.get_boss_resources(GameState.game_content.reforge_config)
	assert_eq(resources.size(), 4)
	for action_id in resources:
		var item_name := GameState.game_content.get_display_name(resources[action_id])
		assert_has(texts, "+10 " + item_name, String(action_id))

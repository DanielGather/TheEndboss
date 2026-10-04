extends UiStateTestCase

# Smoke-Test der Hauptszene (Phase 5b, Vorgabe): Hauptszene instanziieren, Kupfererz geben,
# `smelt_ingot_copper` herstellen. Erwartet (aus `recipes.config.ts` nachgerechnet): 10 Kupfererz
# weg, 1 Kupferbarren im Inventar, +10 Schmelz-XP, Spielstand gespeichert (Fälschung als
# `SaveRepository`). Kein Tick, kein Warten: Alles geschieht auf Knopfdruck.
#
# Der Test klickt wie ein Spieler: Er gibt das Erz über den Debug-Item-Geber (er bucht über
# `GameState.collect_dungeon_loot`), wählt das Rezept in der Liste und drückt "Herstellen". Der
# echte Spielstand unter `user://` bleibt unberührt: Die Hauptszene verdrahtet nur dann das echte
# Repository, wenn der `SaveService` noch keins hat, und `UiStateTestCase` gibt ihm vorher die
# Fälschung (Beschluss 33).

const MainScene = preload("res://src/features/main/main.tscn")


func _build_main() -> MainScreen:
	return add_child_autofree(MainScene.instantiate()) as MainScreen


func _find_button(root_node: Node, button_text: String) -> Button:
	for found_node in root_node.find_children("*", "Button", true, false):
		if (found_node as Button).text == button_text:
			return found_node as Button
	fail_test('Kein Knopf "%s"' % button_text)
	return null


func test_the_main_scene_starts_the_game_through_the_fake_repository() -> void:
	_build_main()

	assert_eq(repository.load_count, 1, "geladen wurde über die Fälschung")
	assert_eq(GameState.load_state, GameState.LoadState.LOADED)
	assert_true(GameState.has_game())


func test_smelting_ore_gives_an_ingot_and_xp_and_saves() -> void:
	var main := _build_main()
	repository.saved_documents.clear()

	# Erz geben: zehn Kupfererz pro Klick auf den Debug-Item-Geber.
	_find_button(main, "+10 Kupfererz").pressed.emit()
	repository.saved_documents.clear()

	# Das Rezept in der Liste wählen und herstellen.
	var smelting_panel := main.find_child("SmeltingPanel", true, false)
	var copper_entry: RecipeListEntry = null
	for entry_node in smelting_panel.get_node("%RecipeList").get_children():
		if (entry_node as RecipeListEntry).get_recipe_id() == "smelt_ingot_copper":
			copper_entry = entry_node as RecipeListEntry
	assert_not_null(copper_entry, "Rezept smelt_ingot_copper in der Liste")
	(copper_entry.get_node("%Frame") as Button).pressed.emit()
	var craft_button := smelting_panel.get_node("%Detail").get_node("%CraftButton") as Button
	assert_false(craft_button.disabled, "10 Kupfererz reichen")
	craft_button.pressed.emit()

	var inventory := GameState.save_data.inventory
	assert_eq(inventory["raw_ore_copper"], 0, "10 Kupfererz verbraucht")
	assert_eq(inventory["ingot_copper"], 1, "1 Kupferbarren")
	var progress := GameState.save_data.skills.get_progress(Skills.SkillType.SMELTING)
	assert_eq(progress.xp, 10, "+10 Schmelz-XP")
	assert_eq(repository.saved_documents.size(), 1, "genau einmal gespeichert")
	assert_eq(repository.saved_documents[0], GameState.save_data.to_dict())


func test_the_loot_panel_shows_the_result() -> void:
	var main := _build_main()
	_find_button(main, "+10 Kupfererz").pressed.emit()
	var smelting_panel := main.find_child("SmeltingPanel", true, false)
	(
		(smelting_panel.get_node("%RecipeList").get_child(0).get_node("%Frame") as Button)
		. pressed
		. emit()
	)

	(smelting_panel.get_node("%Detail").get_node("%CraftButton") as Button).pressed.emit()

	# Das Erz ist aufgebraucht (Menge 0, nicht mehr gezeigt), der Barren liegt in Slot 1.
	var loot_panel := main.find_child("LootPanel", true, false)
	assert_eq((loot_panel.get_node("%CountLabel") as Label).text, "1 / 16 Slots belegt")

extends GameStateTestCase

# Neu, ohne TS-Vorlage: `GameState.check_smithing_recipe` fragt, ob ein Schmiede-Rezept jetzt
# herstellbar wäre, ohne es herzustellen. In TheIdle ruft `SmithingPanel.tsx` dafür
# `planSmithingCraft` mit dem Zustand des Stores selbst auf (`craftPlan.message` steht neben dem
# Knopf); hier liest die Oberfläche nur den `GameState` (Beschluss 35) und bekommt dasselbe
# Ergebnis wie `craft_smithing_recipe`: Erfolg oder den Fehlschlag mit dem Code und der Meldung
# von `plan_smithing_craft`. Die Abfrage ändert nichts, meldet kein Signal und speichert nicht.
#
# Erwartete Werte (aus smithingRecipes.config.ts): craft_iron_hat = 3 Kupferbarren, Level 1, 30 XP.
# Ein Rezept mit höherem Level gibt es in der echten Config nicht; dafür nimmt der Test den kleinen
# Inhalt aus `ContentFixture` und setzt das Level darin auf 2.


func _hat_character(ingot_quantity: int) -> SaveData:
	return character_with_inventory({"ingot_copper": ingot_quantity})


func test_a_craftable_recipe_is_ok() -> void:
	start_with(_hat_character(3))

	var outcome := game_state.check_smithing_recipe("craft_iron_hat")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])


func test_missing_material_names_the_code_and_the_message_of_the_craft() -> void:
	start_with(_hat_character(2))

	var outcome := game_state.check_smithing_recipe("craft_iron_hat")

	assert_eq(outcome.code, ErrorCodes.SMITHING_MISSING_MATERIALS)
	assert_eq(outcome.message, "Nicht genug Material")


func test_a_full_storage_names_the_code_and_the_message_of_the_craft() -> void:
	var storage_size := game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			full_storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	start_with(_hat_character(3).with_storage_grid(full_storage))

	var outcome := game_state.check_smithing_recipe("craft_iron_hat")

	assert_eq(outcome.code, ErrorCodes.SMITHING_STORAGE_FULL)
	assert_eq(outcome.message, "Das Lager ist voll")


func test_a_missing_level_names_the_code_and_the_level() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].required_level = 2
	game_state.setup(content, save_service)
	repository.load_outcome = LoadedSave.create(
		SaveData.create_new(content).with_inventory({"ingot_copper": 3})
	)
	game_state.load_game()

	var outcome := game_state.check_smithing_recipe("craft_iron_hat")

	assert_eq(outcome.code, ErrorCodes.SMITHING_LEVEL_TOO_LOW)
	assert_eq(outcome.message, "Benötigt Schmiede-Level 2")


func test_an_unknown_recipe_is_named() -> void:
	start_with(_hat_character(3))

	var outcome := game_state.check_smithing_recipe("craft_does_not_exist")

	assert_eq(outcome.code, ErrorCodes.SMITHING_UNKNOWN_RECIPE)


func test_without_a_game_the_check_says_so() -> void:
	var outcome := game_state.check_smithing_recipe("craft_iron_hat")

	assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)


func test_the_check_changes_nothing_and_saves_nothing() -> void:
	start_with(_hat_character(3))
	var state_before := game_state.save_data

	var outcome := game_state.check_smithing_recipe("craft_iron_hat")

	assert_true(outcome.is_ok)
	assert_same(game_state.save_data, state_before, "der Zustand bleibt dasselbe Objekt")
	assert_not_saved()
	for signal_name: String in [
		"stats_changed",
		"skill_changed",
		"inventory_changed",
		"grid_changed",
		"account_stats_changed",
		"events_added"
	]:
		assert_signal_not_emitted(game_state, signal_name)


func test_the_check_agrees_with_the_craft() -> void:
	# Was die Abfrage ablehnt, lehnt das Herstellen mit demselben Code ab; was sie erlaubt, gelingt.
	start_with(_hat_character(2))
	var refused_check := game_state.check_smithing_recipe("craft_iron_hat")
	var refused_craft := game_state.craft_smithing_recipe("craft_iron_hat")
	assert_eq(refused_craft.code, refused_check.code)

	start_with(_hat_character(3))
	var allowed_check := game_state.check_smithing_recipe("craft_iron_hat")
	var allowed_craft := game_state.craft_smithing_recipe("craft_iron_hat")
	assert_true(allowed_check.is_ok)
	assert_true(allowed_craft.is_ok)

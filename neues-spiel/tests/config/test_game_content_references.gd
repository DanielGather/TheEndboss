extends GutTest

# Portiert aus den Config-Tests der Referenz (TheIdle), 10 Ablehnungsfälle. Sie brauchen die ganze
# Item-Liste oder die Skill-Config und stehen deshalb bei `GameContent` (Regel 4: ein einzelnes Item
# oder Rezept prüft nur sich selbst, siehe test_item_defs.gd und die test_*_recipe_def.gd):
# - items.config.test.ts: "rejects a duplicate id"
# - recipes.config.test.ts: "rejects a duplicate id", "rejects a dangling output_item_id",
#   "rejects a recipe that outputs equipment", "rejects a dangling input item_id"
# - smithingRecipes.config.test.ts: "rejects a duplicate id", "rejects an output that is not an
#   equipment item", "rejects a dangling output_item_id", "rejects a required_level outside the
#   smithing level range" (entfällt mit den Stations-Leveln am 06.12.2026; an seiner Stelle steht
#   die Freischaltung des Rezepts), "rejects a dangling input item_id"
# Der Test zur Freischaltung eines Schmelz-Rezepts hat keine TS-Vorlage.
# - inventoryGrid.test.ts: validateInventoryGridConfig (5 Tests). "rejects an equipment item that
#   lost its shape" meldet hier das Pflichtfeld `shape` (Regel 4); die Form selbst prüft
#   `GridEquipmentItemDef.validate()`, die Starter-Items und das Passen ins leere Raster
#   `GameContent`. Drei Tests ohne Vorlage: unbekannte Starter-ID, eine Form, die in keins der
#   Raster passt, und eine ungültige Rastergröße.


func _assert_single_problem(problems: Array[String], expected_text: String) -> void:
	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.size() == 1:
		assert_string_contains(problems[0], expected_text)


# items.config.test.ts


func test_a_duplicate_item_id_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.items.append(ContentFixture.build_stackable("ingot_copper"))

	_assert_single_problem(content.validate(), "doppelte Item-ID")


# recipes.config.test.ts


func test_a_duplicate_smelting_recipe_id_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smelting_recipes.append(content.smelting_recipes[0])

	_assert_single_problem(content.validate(), "doppelte Schmelz-Rezept-ID")


func test_a_smelting_recipe_with_an_unknown_output_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smelting_recipes[0].output_item_id = "does_not_exist"

	var problems := content.validate()

	_assert_single_problem(problems, "output_item_id")
	assert_string_contains(problems[0], "smelt_ingot_copper")


func test_a_smelting_recipe_that_outputs_equipment_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smelting_recipes[0].output_item_id = "gear_head"

	var problems := content.validate()

	_assert_single_problem(problems, "Ausrüstung")
	assert_string_contains(problems[0], "smelt_ingot_copper")


func test_a_smelting_recipe_with_an_unknown_input_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smelting_recipes[0].inputs = [RecipeInput.create("does_not_exist", 1)]

	var problems := content.validate()

	_assert_single_problem(problems, "inputs[0]")
	assert_string_contains(problems[0], "does_not_exist")


func test_a_smelting_recipe_whose_requirement_names_an_unknown_dungeon_is_rejected() -> void:
	var content := ContentFixture.build_content()
	var requirement := DungeonUnlockRequirement.new()
	requirement.dungeon_id = "no_such_dungeon"
	requirement.locked_text = "Schaffe etwas"
	content.smelting_recipes[0].unlock_requirement = requirement

	var problems := content.validate()

	_assert_single_problem(problems, "unlock_requirement")
	assert_string_contains(problems[0], "smelt_ingot_copper")
	assert_string_contains(problems[0], "no_such_dungeon")


# smithingRecipes.config.test.ts


func test_a_duplicate_smithing_recipe_id_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes.append(content.smithing_recipes[0])

	_assert_single_problem(content.validate(), "doppelte Schmiede-Rezept-ID")


func test_a_smithing_output_that_is_not_an_equipment_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].output_item_id = "ingot_copper"

	_assert_single_problem(content.validate(), "kein Ausrüstungs-Item")


func test_a_smithing_recipe_with_an_unknown_output_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].output_item_id = "does_not_exist"

	_assert_single_problem(content.validate(), "output_item_id")


func test_a_smithing_recipe_whose_requirement_has_no_text_is_rejected() -> void:
	var content := ContentFixture.build_content()
	var requirement := DungeonUnlockRequirement.new()
	requirement.kind = DungeonUnlockRequirement.Kind.BOSS_DEFEATED
	requirement.boss_id = "no_such_boss"
	content.smithing_recipes[0].unlock_requirement = requirement

	var problems := content.validate()

	assert_eq(problems.size(), 2, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], "locked_text fehlt")
	assert_string_contains(problems[1], 'Boss "no_such_boss" ist unbekannt')


func test_a_smithing_recipe_with_an_unknown_input_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].inputs = [RecipeInput.create("does_not_exist", 1)]

	var problems := content.validate()

	_assert_single_problem(problems, "inputs[0]")
	assert_string_contains(problems[0], "does_not_exist")


# inventoryGrid.test.ts: validateInventoryGridConfig


func test_the_real_content_has_a_valid_inventory_grid_setup() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent
	assert_not_null(content)
	if content == null:
		return

	assert_eq(content.validate(), [] as Array[String])


func test_an_uneven_shape_is_explained_instead_of_failing_silently() -> void:
	var content := ContentFixture.build_content()
	content.items[2].shape = ItemShape.from_rows(PackedStringArray(["X", "XX"]))

	var problems := content.validate()

	_assert_single_problem(problems, "unterschiedlich lang")
	assert_string_contains(problems[0], "gear_head")


func test_an_equipment_item_without_a_shape_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.items[2].shape = null

	var problems := content.validate()

	_assert_single_problem(problems, "shape fehlt")
	assert_string_contains(problems[0], "gear_head")


func test_a_starter_item_that_is_not_equipment_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.starter_storage_item_ids = ["ingot_copper"] as Array[String]

	_assert_single_problem(content.validate(), 'Starter-Item "ingot_copper"')


func test_a_shape_that_cannot_fit_into_the_active_grid_is_rejected() -> void:
	var content := ContentFixture.build_content()
	var huge_rows := PackedStringArray()
	for _row in 9:
		huge_rows.append("XXXXXXXXX")
	content.items[2].shape = ItemShape.from_rows(huge_rows)

	var problems := content.validate()

	_assert_single_problem(problems, "passt nicht")
	assert_string_contains(problems[0], "gear_head")
	assert_string_contains(problems[0], "aktive Raster")


# Zusätze: Fälle ohne TS-Vorlage


func test_an_unknown_starter_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.starter_storage_item_ids = ["does_not_exist"] as Array[String]

	_assert_single_problem(content.validate(), 'Starter-Item "does_not_exist"')


func test_a_shape_that_fits_into_no_grid_is_reported_for_both() -> void:
	var content := ContentFixture.build_content()
	var gigantic_rows := PackedStringArray()
	for _row in 13:
		gigantic_rows.append("XXXXXXXXXXXXX")
	content.items[2].shape = ItemShape.from_rows(gigantic_rows)

	var problems := content.validate()

	assert_eq(problems.size(), 2, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], "aktive Raster")
	assert_string_contains(problems[1], "Lager")


func test_an_invalid_grid_size_is_reported_without_further_fit_problems() -> void:
	var content := ContentFixture.build_content()
	content.inventory_grid_config.active_grid_size = Vector2i(0, 6)

	_assert_single_problem(content.validate(), "active_grid_size")

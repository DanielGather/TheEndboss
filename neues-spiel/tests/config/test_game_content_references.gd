extends GutTest

# Portiert aus den Config-Tests der Referenz (TheIdle), 10 Ablehnungsfälle. Sie brauchen die ganze
# Item-Liste oder die Skill-Config und stehen deshalb bei `GameContent` (Regel 4: ein einzelnes Item
# oder Rezept prüft nur sich selbst, siehe test_item_defs.gd und die test_*_recipe_def.gd):
# - items.config.test.ts: "rejects a duplicate id"
# - recipes.config.test.ts: "rejects a duplicate id", "rejects a dangling output_item_id",
#   "rejects a recipe that outputs equipment", "rejects a dangling input item_id"
# - smithingRecipes.config.test.ts: "rejects a duplicate id", "rejects an output that is not an
#   equipment item", "rejects a dangling output_item_id", "rejects a required_level outside the
#   smithing level range" (Obergrenze), "rejects a dangling input item_id"
# Ein elfter Test (Obergrenze des Levels für Schmelz-Rezepte) hat keine TS-Vorlage.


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
	content.smelting_recipes[0].output_item_id = "iron_hat"

	var problems := content.validate()

	_assert_single_problem(problems, "Ausrüstung")
	assert_string_contains(problems[0], "smelt_ingot_copper")


func test_a_smelting_recipe_with_an_unknown_input_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smelting_recipes[0].inputs = [RecipeInput.create("does_not_exist", 1)]

	var problems := content.validate()

	_assert_single_problem(problems, "inputs[0]")
	assert_string_contains(problems[0], "does_not_exist")


func test_a_smelting_recipe_above_the_smelting_level_range_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smelting_recipes[0].required_level = 4

	_assert_single_problem(content.validate(), "required_level")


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


func test_a_smithing_required_level_above_the_smithing_level_range_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].required_level = 999

	_assert_single_problem(content.validate(), "required_level")


func test_a_smithing_recipe_with_an_unknown_input_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].inputs = [RecipeInput.create("does_not_exist", 1)]

	var problems := content.validate()

	_assert_single_problem(problems, "inputs[0]")
	assert_string_contains(problems[0], "does_not_exist")

extends GutTest

# Portiert aus recipes.config.test.ts (TheIdle), 7 Tests, mit diesen Abweichungen (Regel 4):
# - "accepts the real config as shipped": lädt alle Schmelz-Rezepte und ruft validate() auf.
# - "rejects a non-positive output_quantity": validate() des Rezepts.
# - "rejects a non-recipe skill_type" entfällt als Laufzeittest: Der Skill ergibt sich aus der
#   Klasse (`get_skill_type()`), ein Schmelz-Rezept mit falschem Skill ist nicht darstellbar. Der
#   Test prüft stattdessen, dass die Klasse ihren Skill nennt.
# - "rejects a duplicate id", "rejects a dangling output_item_id", "rejects a recipe that outputs
#   equipment" und "rejects a dangling input item_id" brauchen die ganze Item-Liste. Das Rezept
#   selbst prüft nur die Ausgabe-Art (`describe_output_problem`), alles andere steht in
#   test_game_content.gd.
# Dazu kommen Zusätze ohne TS-Vorlage (Werte der Referenz, Pflichtfelder).
#
# Die Schmelz-Rezepte haben keine Produktionszeit mehr (action_duration_seconds entfällt): Schmelzen
# ist wie Schmieden ein sofortiges Herstellen, siehe docs/migration/NOTES.md.

const RECIPES_DIRECTORY: String = "res://src/config/recipes"

# Erwartung aus RECIPE_DEFS (recipes.config.ts) in TheIdle, ohne die Sägewerk-Rezepte:
# [id, Ausgabe-Item, Ausgabe-Menge, benötigtes Level, XP, Zutat-Item, Zutat-Menge]
const EXPECTED_RECIPES: Array = [
	["smelt_ingot_copper", "ingot_copper", 1, 1, 10, "raw_ore_copper", 10],
	# Seit 20.11.2026 wie Kupfer 10 Erz je Barren (TheIdle: 1; Entscheidung von Daniel).
	["smelt_ingot_iron", "ingot_iron", 1, 10, 30, "raw_ore_iron", 10],
	["smelt_ingot_mithril", "ingot_mithril", 1, 20, 80, "raw_ore_mithril", 1],
]


func _build_recipe() -> SmeltingRecipeDef:
	var recipe := SmeltingRecipeDef.new()
	recipe.id = "smelt_test"
	recipe.output_item_id = "ingot_copper"
	recipe.output_quantity = 1
	recipe.required_level = 1
	recipe.xp_reward = 10
	recipe.inputs = [RecipeInput.create("raw_ore_copper", 2)]
	return recipe


func _load_recipes_by_id() -> Dictionary[String, SmeltingRecipeDef]:
	var recipes_by_id: Dictionary[String, SmeltingRecipeDef] = {}
	for loaded_recipe in ResourceScan.load_all_of_class(RECIPES_DIRECTORY, SmeltingRecipeDef):
		var recipe := loaded_recipe as SmeltingRecipeDef
		recipes_by_id[recipe.id] = recipe
	return recipes_by_id


func _build_item(item_script: GDScript) -> ItemDef:
	var item := item_script.new() as ItemDef
	item.id = "test_item"
	return item


# recipes.config.test.ts


func test_all_smelting_recipe_files_are_valid() -> void:
	var recipes := ResourceScan.load_all_of_class(RECIPES_DIRECTORY, SmeltingRecipeDef)

	assert_gt(recipes.size(), 0, "Keine SmeltingRecipeDef-.tres unter %s" % RECIPES_DIRECTORY)
	for recipe in recipes:
		assert_eq(
			(recipe as SmeltingRecipeDef).validate(), [] as Array[String], recipe.resource_path
		)


func test_a_smelting_recipe_belongs_to_the_smelting_skill() -> void:
	assert_eq(_build_recipe().get_skill_type(), Skills.SkillType.SMELTING)


func test_non_positive_output_quantity_is_rejected() -> void:
	for invalid_quantity: int in [0, -1]:
		var recipe := _build_recipe()
		recipe.output_quantity = invalid_quantity

		var problems := recipe.validate()

		assert_eq(problems.size(), 1, "output_quantity %d" % invalid_quantity)
		assert_string_contains(problems[0], "output_quantity")


func test_a_recipe_that_outputs_equipment_is_rejected() -> void:
	var equipment := _build_item(GridEquipmentItemDef)

	var problem := _build_recipe().describe_output_problem(equipment)

	assert_string_contains(problem, "Ausrüstung")
	assert_string_contains(problem, "Schmiede")


# Zusätze


func test_a_recipe_that_outputs_a_stackable_item_has_no_output_problem() -> void:
	assert_eq(_build_recipe().describe_output_problem(_build_item(StackableItemDef)), "")


func test_valid_recipe_has_no_problems() -> void:
	assert_eq(_build_recipe().validate(), [] as Array[String])


func test_a_recipe_reports_its_output_quantity() -> void:
	var recipe := _build_recipe()
	recipe.output_quantity = 3

	assert_eq(recipe.get_output_quantity(), 3)


func test_recipe_without_id_or_output_item_is_rejected() -> void:
	var recipe := _build_recipe()
	recipe.id = ""
	recipe.output_item_id = ""

	var problems := recipe.validate()

	assert_eq(problems.size(), 2)
	assert_string_contains(problems[0], "id")
	assert_string_contains(problems[1], "output_item_id")


func test_required_level_below_1_is_rejected() -> void:
	var recipe := _build_recipe()
	recipe.required_level = 0

	var problems := recipe.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "required_level")


func test_non_positive_xp_reward_is_rejected() -> void:
	var recipe := _build_recipe()
	recipe.xp_reward = 0

	var problems := recipe.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "xp_reward")


func test_a_recipe_without_inputs_is_rejected() -> void:
	var recipe := _build_recipe()
	recipe.inputs = []

	var problems := recipe.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "inputs")


func test_an_invalid_input_is_reported_with_its_position() -> void:
	var recipe := _build_recipe()
	recipe.inputs = [RecipeInput.create("raw_ore_copper", 2), RecipeInput.create("ingot_iron", 0)]

	var problems := recipe.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "inputs[1]")
	assert_string_contains(problems[0], "quantity")


func test_smelting_recipes_have_the_values_of_the_reference_project() -> void:
	var recipes_by_id := _load_recipes_by_id()

	assert_eq(recipes_by_id.size(), EXPECTED_RECIPES.size(), "Anzahl der Schmelz-Rezepte")
	for expected_recipe: Array in EXPECTED_RECIPES:
		var recipe: SmeltingRecipeDef = recipes_by_id.get(expected_recipe[0])
		assert_not_null(recipe, "Rezept %s fehlt" % expected_recipe[0])
		if recipe == null:
			continue
		assert_eq(recipe.output_item_id, expected_recipe[1], recipe.id)
		assert_eq(recipe.output_quantity, expected_recipe[2], recipe.id)
		assert_eq(recipe.required_level, expected_recipe[3], recipe.id)
		assert_eq(recipe.xp_reward, expected_recipe[4], recipe.id)
		assert_eq(recipe.inputs.size(), 1, recipe.id)
		assert_eq(recipe.inputs[0].item_id, expected_recipe[5], recipe.id)
		assert_eq(recipe.inputs[0].quantity, expected_recipe[6], recipe.id)

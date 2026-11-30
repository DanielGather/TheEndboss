extends GutTest

# Portiert aus smithingRecipes.config.test.ts (TheIdle), 9 Tests. Welche hier laufen und welche in
# test_game_content.gd stehen, hängt davon ab, was ein Test braucht (Regel 4):
# - Das Rezept prüft sich selbst: "accepts the real config as shipped", "rejects a non-positive
#   xp_reward", "rejects a recipe without inputs", "rejects a non-positive input quantity" und
#   die Untergrenze von "rejects a required_level outside the smithing level range".
# - "rejects an output that is not an equipment item" prüft `describe_output_problem`.
# - "rejects a duplicate id", "rejects a dangling output_item_id", "rejects a dangling input
#   item_id" und die Obergrenze des Levels brauchen die Item-Liste und die Skill-Config und stehen
#   in test_game_content.gd.
# Dazu kommen Zusätze ohne TS-Vorlage (Skill der Klasse, Werte der Referenz).

const RECIPES_DIRECTORY: String = "res://src/config/recipes"

# Erwartung aus SMITHING_RECIPE_DEFS (smithingRecipes.config.ts) in TheIdle:
# [id, Ausgabe-Item, benötigtes Level, XP, Zutat-Item, Zutat-Menge]
const EXPECTED_RECIPES: Array = [
	["craft_iron_hat", "iron_hat", 1, 30, "ingot_copper", 3],
	["craft_iron_shoulders", "iron_shoulders", 1, 35, "ingot_copper", 5],
	["craft_copper_gloves", "copper_gloves", 1, 25, "ingot_copper", 3],
	["craft_copper_legs", "copper_legs", 1, 40, "ingot_copper", 5],
	["craft_copper_boots", "copper_boots", 1, 30, "ingot_copper", 2],
	# Neu (PRD_Beute_Fortschrittskette 11.2): die Eisenteile, Barren wie Kupfer, XP × 1,6.
	["craft_iron_helmet", "iron_helmet", 10, 48, "ingot_iron", 3],
	["craft_iron_pauldrons", "iron_pauldrons", 11, 56, "ingot_iron", 5],
	["craft_iron_gloves", "iron_gloves", 12, 40, "ingot_iron", 3],
	["craft_iron_greaves", "iron_greaves", 13, 64, "ingot_iron", 5],
	["craft_iron_boots", "iron_boots", 14, 48, "ingot_iron", 2],
	# Neu (PRD Stäbe/Runen/Passivbaum 4.3): Stäbe, Mengen und XP wie die Beinschienen der Stufe.
	["craft_copper_staff", "copper_staff", 1, 40, "ingot_copper", 5],
	["craft_iron_staff_resonance", "iron_staff_resonance", 13, 64, "ingot_iron", 5],
	["craft_iron_staff_volley", "iron_staff_volley", 13, 64, "ingot_iron", 5],
]


func _build_recipe() -> SmithingRecipeDef:
	var recipe := SmithingRecipeDef.new()
	recipe.id = "craft_test"
	recipe.output_item_id = "iron_hat"
	recipe.required_level = 1
	recipe.xp_reward = 30
	recipe.inputs = [RecipeInput.create("ingot_copper", 3)]
	return recipe


func _load_recipes_by_id() -> Dictionary[String, SmithingRecipeDef]:
	var recipes_by_id: Dictionary[String, SmithingRecipeDef] = {}
	for loaded_recipe in ResourceScan.load_all_of_class(RECIPES_DIRECTORY, SmithingRecipeDef):
		var recipe := loaded_recipe as SmithingRecipeDef
		recipes_by_id[recipe.id] = recipe
	return recipes_by_id


# smithingRecipes.config.test.ts


func test_all_smithing_recipe_files_are_valid() -> void:
	var recipes := ResourceScan.load_all_of_class(RECIPES_DIRECTORY, SmithingRecipeDef)

	assert_gt(recipes.size(), 0, "Keine SmithingRecipeDef-.tres unter %s" % RECIPES_DIRECTORY)
	for recipe in recipes:
		assert_eq(
			(recipe as SmithingRecipeDef).validate(), [] as Array[String], recipe.resource_path
		)


func test_an_output_that_is_not_an_equipment_item_is_rejected() -> void:
	var stackable := StackableItemDef.new()
	stackable.id = "ingot_copper"

	var problem := _build_recipe().describe_output_problem(stackable)

	assert_string_contains(problem, "kein Ausrüstungs-Item")


func test_a_required_level_below_1_is_rejected() -> void:
	var recipe := _build_recipe()
	recipe.required_level = 0

	var problems := recipe.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "required_level")


func test_a_non_positive_xp_reward_is_rejected() -> void:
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


func test_a_non_positive_input_quantity_is_rejected() -> void:
	var recipe := _build_recipe()
	recipe.inputs = [RecipeInput.create("ingot_copper", 0)]

	var problems := recipe.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "inputs[0]")
	assert_string_contains(problems[0], "quantity")


# Zusätze


func test_a_smithing_recipe_belongs_to_the_smithing_skill_and_makes_one_piece() -> void:
	var recipe := _build_recipe()

	assert_eq(recipe.get_skill_type(), Skills.SkillType.SMITHING)
	assert_eq(recipe.get_output_quantity(), 1)


func test_an_equipment_output_has_no_output_problem() -> void:
	var equipment := GridEquipmentItemDef.new()
	equipment.id = "iron_hat"

	assert_eq(_build_recipe().describe_output_problem(equipment), "")


func test_valid_recipe_has_no_problems() -> void:
	assert_eq(_build_recipe().validate(), [] as Array[String])


func test_smithing_recipes_have_the_values_of_the_reference_project() -> void:
	var recipes_by_id := _load_recipes_by_id()

	assert_eq(recipes_by_id.size(), EXPECTED_RECIPES.size(), "Anzahl der Schmiede-Rezepte")
	for expected_recipe: Array in EXPECTED_RECIPES:
		var recipe: SmithingRecipeDef = recipes_by_id.get(expected_recipe[0])
		assert_not_null(recipe, "Rezept %s fehlt" % expected_recipe[0])
		if recipe == null:
			continue
		assert_eq(recipe.output_item_id, expected_recipe[1], recipe.id)
		assert_eq(recipe.required_level, expected_recipe[2], recipe.id)
		assert_eq(recipe.xp_reward, expected_recipe[3], recipe.id)
		assert_eq(recipe.inputs.size(), 1, recipe.id)
		assert_eq(recipe.inputs[0].item_id, expected_recipe[4], recipe.id)
		assert_eq(recipe.inputs[0].quantity, expected_recipe[5], recipe.id)

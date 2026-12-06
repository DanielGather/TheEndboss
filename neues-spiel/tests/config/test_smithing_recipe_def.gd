extends GutTest

# Portiert aus smithingRecipes.config.test.ts (TheIdle). Welche hier laufen und welche in
# test_game_content.gd stehen, hängt davon ab, was ein Test braucht (Regel 4):
# - Das Rezept prüft sich selbst: "rejects a non-positive xp_reward", "rejects a recipe without
#   inputs", "rejects a non-positive input quantity" und die Untergrenze von "rejects a
#   required_level outside the smithing level range".
# - "rejects an output that is not an equipment item" prüft `describe_output_problem`.
# - "rejects a duplicate id", "rejects a dangling output_item_id", "rejects a dangling input
#   item_id" und die Obergrenze des Levels brauchen die Item-Liste und die Skill-Config und stehen
#   in test_game_content.gd.
# Dazu kommen Zusätze ohne TS-Vorlage (Skill der Klasse).
# Seit dem 06.12.2026 gibt es keine Schmiede-Rezepte mehr (Ausrüstung wird gefunden, nicht
# geschmiedet); geprüft wird nur noch die Rezept-Klasse an einem im Test gebauten Rezept.


func _build_recipe() -> SmithingRecipeDef:
	var recipe := SmithingRecipeDef.new()
	recipe.id = "craft_test"
	recipe.output_item_id = "iron_hat"
	recipe.required_level = 1
	recipe.xp_reward = 30
	recipe.inputs = [RecipeInput.create("ingot_copper", 3)]
	return recipe


# smithingRecipes.config.test.ts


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

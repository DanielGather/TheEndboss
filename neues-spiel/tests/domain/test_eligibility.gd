extends GutTest

# Portiert aus eligibility.test.ts (TheIdle), 4 Tests, plus Zusätze für die beiden Einzelprüfungen.
# Unterschied zur Referenz: `getRecipeBlocker` gibt dort den Code oder null zurück, hier ein
# Outcome (Erfolg = nichts blockiert, sonst Fehlschlag mit dem Code aus `ErrorCodes`).


func _build_recipe(required_level: int, recipe_inputs: Array[RecipeInput]) -> SmeltingRecipeDef:
	var recipe := SmeltingRecipeDef.new()
	recipe.id = "test_recipe"
	recipe.required_level = required_level
	recipe.inputs = recipe_inputs
	return recipe


func _single_input_recipe() -> SmeltingRecipeDef:
	return _build_recipe(5, [RecipeInput.create("raw_ore_copper", 2)])


func _available(quantities: Dictionary[String, int]) -> Dictionary[String, int]:
	return quantities


# getRecipeBlocker


func test_nothing_blocks_when_level_and_material_are_enough() -> void:
	var recipe := _single_input_recipe()

	assert_true(Eligibility.get_recipe_blocker(recipe, 5, _available({"raw_ore_copper": 2})).is_ok)
	assert_true(
		Eligibility.get_recipe_blocker(recipe, 12, _available({"raw_ore_copper": 99})).is_ok
	)


func test_the_level_is_named_first_when_it_is_too_low_even_if_the_material_is_missing_too() -> void:
	var recipe := _single_input_recipe()

	var with_material := Eligibility.get_recipe_blocker(
		recipe, 4, _available({"raw_ore_copper": 2})
	)
	var without_material := Eligibility.get_recipe_blocker(recipe, 4, _available({}))

	assert_false(with_material.is_ok)
	assert_eq(with_material.code, ErrorCodes.RECIPE_LEVEL_TOO_LOW)
	assert_false(without_material.is_ok)
	assert_eq(without_material.code, ErrorCodes.RECIPE_LEVEL_TOO_LOW)


func test_the_material_is_named_when_the_level_is_fine_but_there_is_not_enough() -> void:
	var recipe := _single_input_recipe()

	var too_little := Eligibility.get_recipe_blocker(recipe, 5, _available({"raw_ore_copper": 1}))
	var nothing := Eligibility.get_recipe_blocker(recipe, 5, _available({}))

	assert_eq(too_little.code, ErrorCodes.RECIPE_MISSING_MATERIALS)
	assert_eq(nothing.code, ErrorCodes.RECIPE_MISSING_MATERIALS)


func test_every_input_of_a_multi_material_recipe_is_needed() -> void:
	var two_inputs := _build_recipe(
		1, [RecipeInput.create("raw_ore_copper", 1), RecipeInput.create("ingot_iron", 1)]
	)

	var outcome := Eligibility.get_recipe_blocker(two_inputs, 1, _available({"raw_ore_copper": 5}))

	assert_eq(outcome.code, ErrorCodes.RECIPE_MISSING_MATERIALS)


# Zusätze


func test_a_blocker_carries_a_readable_message() -> void:
	var recipe := _single_input_recipe()

	var level_blocker := Eligibility.get_recipe_blocker(recipe, 1, _available({}))
	var material_blocker := Eligibility.get_recipe_blocker(recipe, 5, _available({}))

	assert_false(level_blocker.message.is_empty())
	assert_false(material_blocker.message.is_empty())


func test_level_requirement_is_met_at_and_above_the_required_level() -> void:
	assert_true(Eligibility.meets_level_requirement(5, 5))
	assert_true(Eligibility.meets_level_requirement(6, 5))
	assert_false(Eligibility.meets_level_requirement(4, 5))


func test_inputs_are_enough_at_exactly_the_required_quantity() -> void:
	var recipe_inputs: Array[RecipeInput] = [RecipeInput.create("raw_ore_copper", 10)]

	assert_true(Eligibility.has_enough_inputs(recipe_inputs, _available({"raw_ore_copper": 10})))
	assert_false(Eligibility.has_enough_inputs(recipe_inputs, _available({"raw_ore_copper": 9})))
	assert_false(Eligibility.has_enough_inputs(recipe_inputs, _available({"ingot_copper": 99})))

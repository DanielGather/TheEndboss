extends GutTest

# Portiert aus eligibility.test.ts (TheIdle), plus Zusätze für die Einzelprüfungen. Unterschiede zur
# Referenz: `getRecipeBlocker` gibt dort den Code oder null zurück, hier ein Outcome (Erfolg =
# nichts blockiert, sonst Fehlschlag mit dem Code aus `ErrorCodes`). Und statt eines Levels sperrt
# seit dem 06.12.2026 die Freischaltung des Rezepts (`unlock_requirement`, `is_locked`); die
# echten Rezepte prüft test_recipe_unlock.gd.

const LOCKED_TEXT := "Schaffe Krypta Stufe 3"


func _build_recipe(recipe_inputs: Array[RecipeInput]) -> SmeltingRecipeDef:
	var recipe := SmeltingRecipeDef.new()
	recipe.id = "test_recipe"
	recipe.inputs = recipe_inputs
	return recipe


func _single_input_recipe() -> SmeltingRecipeDef:
	return _build_recipe([RecipeInput.create("raw_ore_copper", 2)])


## Dasselbe Rezept, erst frei, wenn Krypta Stufe 3 geschafft ist.
func _gated_recipe() -> SmeltingRecipeDef:
	var recipe := _single_input_recipe()
	recipe.unlock_requirement = DungeonUnlockRequirement.new()
	recipe.unlock_requirement.dungeon_id = "crypt"
	recipe.unlock_requirement.tier = 3
	recipe.unlock_requirement.locked_text = LOCKED_TEXT
	return recipe


func _available(quantities: Dictionary[String, int]) -> Dictionary[String, int]:
	return quantities


func _blocker(
	recipe: RecipeDef,
	quantities: Dictionary[String, int],
	progress: Dictionary[String, DungeonProgressEntry] = {}
) -> Outcome:
	return Eligibility.get_recipe_blocker(recipe, quantities, progress, {})


# getRecipeBlocker


func test_nothing_blocks_a_free_recipe_with_enough_material() -> void:
	var recipe := _single_input_recipe()

	assert_true(_blocker(recipe, _available({"raw_ore_copper": 2})).is_ok)
	assert_true(_blocker(recipe, _available({"raw_ore_copper": 99})).is_ok)


func test_nothing_blocks_a_gated_recipe_once_its_tier_is_cleared() -> void:
	var recipe := _gated_recipe()
	var material := _available({"raw_ore_copper": 2})

	assert_true(_blocker(recipe, material, SmeltingFixture.crypt_cleared(3)).is_ok)
	assert_true(_blocker(recipe, material, SmeltingFixture.crypt_cleared(7)).is_ok)


func test_the_lock_is_named_first_even_if_the_material_is_missing_too() -> void:
	var recipe := _gated_recipe()
	var progress := SmeltingFixture.crypt_cleared(2)

	var with_material := _blocker(recipe, _available({"raw_ore_copper": 2}), progress)
	var without_material := _blocker(recipe, _available({}), progress)

	assert_false(with_material.is_ok)
	assert_eq(with_material.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(with_material.message, LOCKED_TEXT)
	assert_false(without_material.is_ok)
	assert_eq(without_material.code, ErrorCodes.RECIPE_LOCKED)


func test_the_material_is_named_when_the_recipe_is_free_but_there_is_not_enough() -> void:
	var recipe := _single_input_recipe()

	var too_little := _blocker(recipe, _available({"raw_ore_copper": 1}))
	var nothing := _blocker(recipe, _available({}))

	assert_eq(too_little.code, ErrorCodes.RECIPE_MISSING_MATERIALS)
	assert_eq(nothing.code, ErrorCodes.RECIPE_MISSING_MATERIALS)


func test_every_input_of_a_multi_material_recipe_is_needed() -> void:
	var two_inputs := _build_recipe(
		[RecipeInput.create("raw_ore_copper", 1), RecipeInput.create("ingot_iron", 1)]
	)

	var outcome := _blocker(two_inputs, _available({"raw_ore_copper": 5}))

	assert_eq(outcome.code, ErrorCodes.RECIPE_MISSING_MATERIALS)


# Zusätze


func test_a_blocker_carries_a_readable_message() -> void:
	var lock_blocker := _blocker(_gated_recipe(), _available({}))
	var material_blocker := _blocker(_single_input_recipe(), _available({}))

	assert_false(lock_blocker.message.is_empty())
	assert_false(material_blocker.message.is_empty())


func test_a_locked_recipe_stays_locked_whatever_is_cleared() -> void:
	var recipe := _gated_recipe()
	recipe.is_locked = true

	var lock := Eligibility.get_recipe_lock(recipe, SmeltingFixture.crypt_cleared(9), {})

	assert_eq(lock.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(lock.message, "Noch nicht verfügbar.")


func test_the_lock_alone_does_not_look_at_the_material() -> void:
	assert_true(Eligibility.get_recipe_lock(_single_input_recipe(), {}, {}).is_ok)
	assert_eq(Eligibility.get_recipe_lock(_gated_recipe(), {}, {}).code, ErrorCodes.RECIPE_LOCKED)


func test_inputs_are_enough_at_exactly_the_required_quantity() -> void:
	var recipe_inputs: Array[RecipeInput] = [RecipeInput.create("raw_ore_copper", 10)]

	assert_true(Eligibility.has_enough_inputs(recipe_inputs, _available({"raw_ore_copper": 10})))
	assert_false(Eligibility.has_enough_inputs(recipe_inputs, _available({"raw_ore_copper": 9})))
	assert_false(Eligibility.has_enough_inputs(recipe_inputs, _available({"ingot_copper": 99})))

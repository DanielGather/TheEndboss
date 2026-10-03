extends GutTest

# Neu, ohne TS-Vorlage: RecipeInput ist in TheIdle ein Interface ohne Prüfung. Die Prüfungen
# stammen aus den Config-Tests: "rejects a non-positive input quantity"
# (smithingRecipes.config.test.ts) und die Regel, dass jede Zutat ein Item nennt.


func test_create_sets_item_and_quantity() -> void:
	var recipe_input := RecipeInput.create("raw_ore_copper", 10)

	assert_eq(recipe_input.item_id, "raw_ore_copper")
	assert_eq(recipe_input.quantity, 10)


func test_valid_input_has_no_problems() -> void:
	assert_eq(RecipeInput.create("ingot_copper", 3).validate(), [] as Array[String])


func test_input_without_item_id_is_reported() -> void:
	var problems := RecipeInput.create("", 1).validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "item_id")


func test_non_positive_quantity_is_reported() -> void:
	for invalid_quantity: int in [0, -2]:
		var problems := RecipeInput.create("ingot_copper", invalid_quantity).validate()

		assert_eq(problems.size(), 1, "quantity %d" % invalid_quantity)
		assert_string_contains(problems[0], "quantity")

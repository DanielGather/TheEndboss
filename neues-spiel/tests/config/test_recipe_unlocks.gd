extends GutTest

# Neu (Daniel, 06.12.2026: „Stations-Level entfallen“): Die echten Rezepte haben weder Level noch
# XP. Eisen schmelzen braucht Krypta Stufe 1, Mithril ist noch gesperrt, alles andere ist frei.

const RECIPES_DIR: String = "res://src/config/recipes"

var _content: GameContent


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent


func _all_recipes() -> Array[RecipeDef]:
	var recipes: Array[RecipeDef] = []
	for file_name in DirAccess.get_files_at(RECIPES_DIR):
		if file_name.ends_with(".tres"):
			recipes.append(load("%s/%s" % [RECIPES_DIR, file_name]) as RecipeDef)
	return recipes


func test_every_recipe_file_is_part_of_the_content() -> void:
	var recipes := _all_recipes()

	assert_eq(recipes.size(), 22, "3 Schmelz- und 19 Rahmen-Rezepte")
	for recipe in recipes:
		assert_not_null(recipe)
		var is_known := (
			_content.get_smelting_recipe(recipe.id) == recipe
			or _content.get_jewelcrafting_recipe(recipe.id) == recipe
		)
		assert_true(is_known, "%s steht nicht im Inhalt" % recipe.id)


func test_no_recipe_has_a_level_or_an_xp_reward() -> void:
	for recipe in _all_recipes():
		assert_false("required_level" in recipe, "%s: required_level" % recipe.id)
		assert_false("xp_reward" in recipe, "%s: xp_reward" % recipe.id)


func test_no_recipe_file_still_names_a_level_or_xp() -> void:
	for file_name in DirAccess.get_files_at(RECIPES_DIR):
		if not file_name.ends_with(".tres"):
			continue
		var text := FileAccess.get_file_as_string("%s/%s" % [RECIPES_DIR, file_name])
		assert_false(text.contains("required_level"), file_name)
		assert_false(text.contains("xp_reward"), file_name)


func test_iron_needs_the_first_crypt_tier() -> void:
	var iron := _content.get_smelting_recipe("smelt_ingot_iron")

	assert_false(iron.is_locked)
	assert_not_null(iron.unlock_requirement)
	if iron.unlock_requirement == null:
		return
	assert_eq(iron.unlock_requirement.kind, DungeonUnlockRequirement.Kind.DUNGEON_TIER_REACHED)
	assert_eq(iron.unlock_requirement.dungeon_id, "crypt")
	assert_eq(iron.unlock_requirement.tier, 1)
	assert_eq(iron.unlock_requirement.locked_text, "Schaffe Krypta Stufe 1")
	assert_not_null(_content.dungeon.get_dungeon("crypt"))


func test_mithril_is_locked() -> void:
	assert_true(_content.get_smelting_recipe("smelt_ingot_mithril").is_locked)


func test_everything_else_is_free() -> void:
	for recipe in _all_recipes():
		if recipe.id in ["smelt_ingot_iron", "smelt_ingot_mithril"]:
			continue
		assert_false(recipe.is_locked, recipe.id)
		assert_null(recipe.unlock_requirement, recipe.id)


func test_a_requirement_without_text_or_with_an_unknown_dungeon_or_boss_is_a_problem() -> void:
	var recipe := (
		_content.get_smelting_recipe("smelt_ingot_iron").duplicate(true) as SmeltingRecipeDef
	)

	recipe.unlock_requirement.locked_text = ""
	assert_has(
		RecipeUnlockCheck.find_problems(recipe, _content), "unlock_requirement: locked_text fehlt."
	)

	recipe.unlock_requirement.locked_text = "Schaffe etwas"
	recipe.unlock_requirement.dungeon_id = "no_such_dungeon"
	assert_has(
		RecipeUnlockCheck.find_problems(recipe, _content),
		'unlock_requirement: Dungeon "no_such_dungeon" ist unbekannt.'
	)

	recipe.unlock_requirement.dungeon_id = ""
	assert_has(
		RecipeUnlockCheck.find_problems(recipe, _content), "unlock_requirement: dungeon_id fehlt."
	)

	recipe.unlock_requirement.kind = DungeonUnlockRequirement.Kind.BOSS_DEFEATED
	recipe.unlock_requirement.boss_id = "no_such_boss"
	assert_has(
		RecipeUnlockCheck.find_problems(recipe, _content),
		'unlock_requirement: Boss "no_such_boss" ist unbekannt.'
	)

	recipe.unlock_requirement.boss_id = "warlock"
	assert_eq(RecipeUnlockCheck.find_problems(recipe, _content), [] as Array[String])


func test_the_real_recipes_have_no_unlock_problems() -> void:
	for recipe in _all_recipes():
		assert_eq(RecipeUnlockCheck.find_problems(recipe, _content), [] as Array[String], recipe.id)

class_name Eligibility
extends RefCounted
## Reine Entscheidung "darf dieses Rezept jetzt hergestellt werden?" (eligibility.ts). Die UI
## übersetzt den Code in einen Text, die Herstell-Logik prüft weiterhin die beiden Einzelprüfungen.


static func meets_level_requirement(skill_level: int, required_level: int) -> bool:
	return skill_level >= required_level


## `available_quantities` ordnet jeder Item-ID die vorhandene Menge zu (fehlt sie, ist es 0).
static func has_enough_inputs(
	inputs: Array[RecipeInput], available_quantities: Dictionary[String, int]
) -> bool:
	for recipe_input in inputs:
		if available_quantities.get(recipe_input.item_id, 0) < recipe_input.quantity:
			return false
	return true


## Erfolg, wenn nichts blockiert, sonst der erste Grund als Fehlschlag: zuerst das Level
## (`RECIPE_LEVEL_TOO_LOW`), dann das Material (`RECIPE_MISSING_MATERIALS`).
static func get_recipe_blocker(
	recipe: RecipeDef, skill_level: int, available_quantities: Dictionary[String, int]
) -> Outcome:
	if not meets_level_requirement(skill_level, recipe.required_level):
		return Outcome.failure(
			ErrorCodes.RECIPE_LEVEL_TOO_LOW, "Benötigt Level %d." % recipe.required_level
		)
	if not has_enough_inputs(recipe.inputs, available_quantities):
		return Outcome.failure(ErrorCodes.RECIPE_MISSING_MATERIALS, "Nicht genug Material.")
	return Outcome.success()

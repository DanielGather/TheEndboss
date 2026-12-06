class_name Eligibility
extends RefCounted
## Reine Entscheidung "darf dieses Rezept jetzt hergestellt werden?" (eligibility.ts). Die UI
## übersetzt den Code in einen Text. Die Stationen haben kein Level mehr (Daniel, 06.12.2026): Was
## ein Rezept sperrt, steht am Rezept (`RecipeDef.unlock_requirement`, `is_locked`) und hängt am
## Fortschritt in den Dungeons und an den Boss-Rekorden.

## Meldung eines Rezepts, das noch gar nicht verfügbar ist (`RecipeDef.is_locked`).
const NOT_AVAILABLE_TEXT: String = "Noch nicht verfügbar."


## `available_quantities` ordnet jeder Item-ID die vorhandene Menge zu (fehlt sie, ist es 0).
static func has_enough_inputs(
	inputs: Array[RecipeInput], available_quantities: Dictionary[String, int]
) -> bool:
	for recipe_input in inputs:
		if available_quantities.get(recipe_input.item_id, 0) < recipe_input.quantity:
			return false
	return true


## Erfolg, wenn das Rezept freigeschaltet ist, sonst `RECIPE_LOCKED` mit dem Text für den Spieler:
## "Noch nicht verfügbar." für ein gesperrtes Rezept, sonst der `locked_text` seiner Voraussetzung.
static func get_recipe_lock(
	recipe: RecipeDef,
	dungeon_progress: Dictionary[String, DungeonProgressEntry],
	boss_records: Dictionary[String, BossRecord]
) -> Outcome:
	if recipe.is_locked:
		return Outcome.failure(ErrorCodes.RECIPE_LOCKED, NOT_AVAILABLE_TEXT)
	var requirement := recipe.unlock_requirement
	if not DungeonProgress.is_requirement_met(requirement, dungeon_progress, boss_records):
		return Outcome.failure(ErrorCodes.RECIPE_LOCKED, requirement.locked_text)
	return Outcome.success()


## Erfolg, wenn nichts blockiert, sonst der erste Grund als Fehlschlag: zuerst die Freischaltung
## (`RECIPE_LOCKED`), dann das Material (`RECIPE_MISSING_MATERIALS`).
static func get_recipe_blocker(
	recipe: RecipeDef,
	available_quantities: Dictionary[String, int],
	dungeon_progress: Dictionary[String, DungeonProgressEntry],
	boss_records: Dictionary[String, BossRecord]
) -> Outcome:
	var lock := get_recipe_lock(recipe, dungeon_progress, boss_records)
	if not lock.is_ok:
		return lock
	if not has_enough_inputs(recipe.inputs, available_quantities):
		return Outcome.failure(ErrorCodes.RECIPE_MISSING_MATERIALS, "Nicht genug Material.")
	return Outcome.success()

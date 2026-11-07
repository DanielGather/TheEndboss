class_name SmithingCraft
extends RefCounted
## Sofortiges Herstellen in der Schmiede (smithingCraft.ts in TheIdle) - es gibt keine
## Produktionszeit (siehe `SmithingRecipeDef`). Zwei reine Schritte, kein I/O, keine Zeit:
##   1. `plan_smithing_craft`  - ENTSCHEIDUNG: darf dieses Rezept jetzt hergestellt werden? (Rezept
##      bekannt, Level, Material, Platz im Lager)
##   2. `apply_smithing_craft` - AKTION: Material abziehen, Stück ins Lager legen, XP gutschreiben -
##      nur mit einem gültigen Plan aufrufbar.
## Zustand und Speichern gehören `GameState` (Phase 5, `craft_smithing_recipe`).

## Präfix der Instanz-IDs gefertigter Stücke. Zusammen mit `equipment_crafted_count` ergibt sich
## `crafted-<n>`; `SaveData.from_dict` prüft, dass keine ID mit diesem Präfix den Zähler
## vorwegnimmt.
const INSTANCE_ID_PREFIX: String = "crafted-"


## Entscheidet, ob das Rezept jetzt hergestellt werden darf. Erfolg ist ein `SmithingCraftPlan`.
## Fehlschlag, in dieser Reihenfolge: SMITHING_UNKNOWN_RECIPE, SMITHING_LEVEL_TOO_LOW,
## SMITHING_MISSING_MATERIALS, SMITHING_STORAGE_FULL (kein Platz im Lager, dann wird auch kein
## Material verbraucht).
static func plan_smithing_craft(
	state: CraftingState, recipe_id: String, game_content: GameContent
) -> Outcome:
	var recipe := game_content.get_smithing_recipe(recipe_id)
	if recipe == null:
		return Outcome.failure(
			ErrorCodes.SMITHING_UNKNOWN_RECIPE, "Unbekanntes Rezept: %s" % recipe_id
		)

	if not Eligibility.meets_level_requirement(state.skills.smithing.level, recipe.required_level):
		return Outcome.failure(
			ErrorCodes.SMITHING_LEVEL_TOO_LOW, "Benötigt Schmiede-Level %d" % recipe.required_level
		)

	if not Eligibility.has_enough_inputs(recipe.inputs, state.inventory):
		return Outcome.failure(ErrorCodes.SMITHING_MISSING_MATERIALS, "Nicht genug Material")

	var addition := InventoryGrid.add_item_with_full_failure(
		state.storage_grid,
		game_content.inventory_grid_config.storage_grid_size,
		game_content.get_equipment_shapes_by_item_id(),
		recipe.output_item_id,
		_next_crafted_instance_id(state),
		ErrorCodes.SMITHING_STORAGE_FULL,
		"Das Lager ist voll"
	)
	if not addition.is_ok:
		return addition

	return SmithingCraftPlan.create(recipe, (addition as GridAddition).entries)


## Führt einen gültigen Plan aus: zieht das Material ab, legt das Stück ins Lager, schreibt die XP
## dem Schmieden gut und zählt das gefertigte Stück. Gibt den neuen Zustand und die Ereignisse
## zurück; der übergebene Zustand bleibt unverändert.
static func apply_smithing_craft(
	state: CraftingState, plan: SmithingCraftPlan, game_content: GameContent
) -> CraftResult:
	var recipe := plan.recipe

	var inventory: Dictionary[String, int] = state.inventory.duplicate()
	for recipe_input in recipe.inputs:
		inventory[recipe_input.item_id] -= recipe_input.quantity

	var smithing_progress := state.skills.smithing
	var xp_application := game_content.get_level_curve(Skills.SkillType.SMITHING).apply_xp(
		smithing_progress.xp, smithing_progress.level, recipe.xp_reward
	)

	var events: Array[GameEvent] = [
		GameEvent.crafted(
			Skills.SkillType.SMITHING,
			recipe.output_item_id,
			recipe.get_output_quantity(),
			recipe.xp_reward
		)
	]
	if xp_application.leveled_up:
		events.append(GameEvent.level_up(Skills.SkillType.SMITHING, xp_application.new_level))

	var skills := state.skills.with_progress(
		Skills.SkillType.SMITHING,
		SkillProgress.create(xp_application.new_level, xp_application.new_xp)
	)
	var crafted_state := CraftingState.create(
		skills,
		inventory,
		plan.storage_grid_with_item,
		AccountStats.add_crafted_equipment(state.account_stats),
		state.item_qualities,
		state.item_artwork_effects,
		state.quality_pity
	)
	return CraftResult.create(crafted_state, events)


## Instanz-ID des nächsten gefertigten Stücks. `equipment_crafted_count` sinkt nie, daher sind die
## IDs eindeutig. (Die Begründung der Referenz, der Server erkenne neue Stücke an unbekannten IDs,
## gilt lokal nicht mehr; die Regel bleibt.)
static func _next_crafted_instance_id(state: CraftingState) -> String:
	return "%s%d" % [INSTANCE_ID_PREFIX, state.account_stats.equipment_crafted_count]

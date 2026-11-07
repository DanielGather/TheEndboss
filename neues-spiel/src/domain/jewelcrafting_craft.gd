class_name JewelcraftingCraft
extends RefCounted
## Sofortiges Herstellen beim Juwelier (PRD Juwelier 8), nach dem Muster von `SmithingCraft`. Es
## gibt keine Produktionszeit. Zwei reine Schritte, kein I/O, keine Zeit:
##   1. `plan_jewelcrafting_craft`  - ENTSCHEIDUNG: darf dieses Rezept jetzt hergestellt werden?
##      (Rezept bekannt, Level, Material, Platz im Lager)
##   2. `apply_jewelcrafting_craft` - AKTION: Material abziehen, Rahmen ins Lager legen, XP
##      gutschreiben - nur mit einem gültigen Plan aufrufbar.
## Zustand und Speichern gehören `GameState` (`craft_jewelcrafting_recipe`). Ein Rahmen zählt als
## gefertigte Ausrüstung und teilt sich den Zähler und das Präfix der Instanz-IDs mit der Schmiede
## (`SmithingCraft.INSTANCE_ID_PREFIX`).


## Entscheidet, ob das Rezept jetzt hergestellt werden darf. Erfolg ist ein
## `JewelcraftingCraftPlan`. Fehlschlag, in dieser Reihenfolge: JEWELCRAFTING_UNKNOWN_RECIPE,
## JEWELCRAFTING_LEVEL_TOO_LOW, JEWELCRAFTING_MISSING_MATERIALS, JEWELCRAFTING_STORAGE_FULL (kein
## Platz im Lager, dann wird auch kein Material verbraucht).
static func plan_jewelcrafting_craft(
	state: CraftingState, recipe_id: String, game_content: GameContent
) -> Outcome:
	var recipe := game_content.get_jewelcrafting_recipe(recipe_id)
	if recipe == null:
		return Outcome.failure(
			ErrorCodes.JEWELCRAFTING_UNKNOWN_RECIPE, "Unbekanntes Rezept: %s" % recipe_id
		)

	if not Eligibility.meets_level_requirement(
		state.skills.jewelcrafting.level, recipe.required_level
	):
		return Outcome.failure(
			ErrorCodes.JEWELCRAFTING_LEVEL_TOO_LOW,
			"Benötigt Juwelier-Level %d" % recipe.required_level
		)

	if not Eligibility.has_enough_inputs(recipe.inputs, state.inventory):
		return Outcome.failure(ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS, "Nicht genug Material")

	var addition := InventoryGrid.add_item_with_full_failure(
		state.storage_grid,
		game_content.inventory_grid_config.storage_grid_size,
		game_content.get_equipment_shapes_by_item_id(),
		recipe.output_item_id,
		_next_crafted_instance_id(state),
		ErrorCodes.JEWELCRAFTING_STORAGE_FULL,
		"Das Lager ist voll"
	)
	if not addition.is_ok:
		return addition

	return JewelcraftingCraftPlan.create(recipe, (addition as GridAddition).entries)


## Führt einen gültigen Plan aus: zieht das Material ab, legt den Rahmen ins Lager, schreibt die XP
## dem Juwelier gut und zählt das gefertigte Stück. Gibt den neuen Zustand und die Ereignisse
## zurück; der übergebene Zustand bleibt unverändert.
static func apply_jewelcrafting_craft(
	state: CraftingState, plan: JewelcraftingCraftPlan, game_content: GameContent
) -> CraftResult:
	var recipe := plan.recipe

	var inventory: Dictionary[String, int] = state.inventory.duplicate()
	for recipe_input in recipe.inputs:
		inventory[recipe_input.item_id] -= recipe_input.quantity

	var jewelcrafting_progress := state.skills.jewelcrafting
	var xp_application := game_content.get_level_curve(Skills.SkillType.JEWELCRAFTING).apply_xp(
		jewelcrafting_progress.xp, jewelcrafting_progress.level, recipe.xp_reward
	)

	var events: Array[GameEvent] = [
		GameEvent.crafted(
			Skills.SkillType.JEWELCRAFTING,
			recipe.output_item_id,
			recipe.get_output_quantity(),
			recipe.xp_reward
		)
	]
	if xp_application.leveled_up:
		var unlocked_names := _find_unlocked_names(
			jewelcrafting_progress.level, xp_application.new_level, game_content
		)
		events.append(
			GameEvent.level_up(
				Skills.SkillType.JEWELCRAFTING, xp_application.new_level, unlocked_names
			)
		)

	var skills := state.skills.with_progress(
		Skills.SkillType.JEWELCRAFTING,
		SkillProgress.create(xp_application.new_level, xp_application.new_xp)
	)
	var crafted_state := CraftingState.create(
		skills,
		inventory,
		plan.storage_grid_with_item,
		AccountStats.add_crafted_equipment(state.account_stats)
	)
	return CraftResult.create(crafted_state, events)


## Die Namen der Ergebnisse aller Rezepte, die ein Level-up von `old_level` auf `new_level`
## freischaltet, alphabetisch (für den Hinweis "Neu: ..." in der Level-up-Meldung).
static func _find_unlocked_names(
	old_level: int, new_level: int, game_content: GameContent
) -> Array[String]:
	var unlocked_names: Array[String] = []
	for recipe in game_content.jewelcrafting_recipes:
		if recipe.required_level <= old_level or recipe.required_level > new_level:
			continue
		var output_item := game_content.get_item(recipe.output_item_id)
		if output_item != null:
			unlocked_names.append(output_item.display_name)
	unlocked_names.sort()
	return unlocked_names


static func _next_crafted_instance_id(state: CraftingState) -> String:
	return "%s%d" % [SmithingCraft.INSTANCE_ID_PREFIX, state.account_stats.equipment_crafted_count]

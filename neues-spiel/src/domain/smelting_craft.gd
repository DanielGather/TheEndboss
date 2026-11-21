class_name SmeltingCraft
extends RefCounted
## Sofortiges Herstellen beim Schmelzen (Beschluss 20, Vorbild `SmithingCraft` / smithingCraft.ts).
## In TheIdle schmilzt die Zeit-Engine (processing.ts) über die Zeit; hier gibt es keine
## Produktionszeit, kein Fortschritt, keine Ertragsreste. Zwei reine Schritte, kein I/O, keine Zeit:
##   1. `plan_smelting_craft`  - ENTSCHEIDUNG: darf dieses Rezept jetzt hergestellt werden? (Rezept
##      bekannt, Level, Material, Platz in Taschen und Lager)
##   2. `apply_smelting_craft` - AKTION: Material abziehen, Ergebnis ins Inventar legen, XP
##      gutschreiben - nur mit einem gültigen Plan aufrufbar.
## Zutaten, Ergebnis, Menge, Level und XP stehen im `SmeltingRecipeDef` (1:1 aus recipes.config.ts).
## Zustand und Speichern gehören `GameState` (Phase 5, `craft_smelting_recipe`).


## Entscheidet, ob das Rezept jetzt hergestellt werden darf. Erfolg ist ein `SmeltingCraftPlan`.
## Fehlschlag, in dieser Reihenfolge: SMELTING_UNKNOWN_RECIPE, RECIPE_LEVEL_TOO_LOW und
## RECIPE_MISSING_MATERIALS (beide aus `Eligibility`), SMELTING_UNKNOWN_OUTPUT_ITEM (das Rezept
## verweist auf ein Ergebnis-Item, das es nicht gibt: ein Config-Fehler, nach
## `GameContent.validate()` unmöglich), SMELTING_INVENTORY_FULL (für das Ergebnis ist in den
## passenden Taschen und im Lager kein Platz mehr; dann wird auch kein Material verbraucht - die
## Referenz zog das Material ab und verwarf das Ergebnis still).
##
## Der Platz wird nach dem Abziehen der Zutaten geprüft: Verbraucht das Schmelzen einen Stapel ganz,
## sind seine Felder danach frei und das Ergebnis darf sie belegen.
static func plan_smelting_craft(
	state: CraftingState, recipe_id: String, game_content: GameContent
) -> Outcome:
	var recipe := game_content.get_smelting_recipe(recipe_id)
	if recipe == null:
		return Outcome.failure(
			ErrorCodes.SMELTING_UNKNOWN_RECIPE, "Unbekanntes Rezept: %s" % recipe_id
		)

	var blocker := Eligibility.get_recipe_blocker(
		recipe, state.skills.smelting.level, state.holdings.get_quantities()
	)
	if not blocker.is_ok:
		return blocker

	# Nach GameContent.validate() unmöglich. Ohne diese Prüfung würde ein unbekanntes Ergebnis
	# unten als "Inventar voll" gemeldet.
	if game_content.get_item(recipe.output_item_id) == null:
		push_error(
			(
				'%s: Rezept "%s" hat das unbekannte Ergebnis-Item "%s".'
				% [ErrorCodes.SMELTING_UNKNOWN_OUTPUT_ITEM, recipe.id, recipe.output_item_id]
			)
		)
		return Outcome.failure(
			ErrorCodes.SMELTING_UNKNOWN_OUTPUT_ITEM,
			'Das Ergebnis-Item "%s" des Rezepts gibt es nicht.' % recipe.output_item_id
		)

	var insertion := (
		state
		. holdings
		. with_inputs_taken(recipe.inputs, game_content)
		. with_material_added(recipe.output_item_id, recipe.output_quantity, game_content)
	)
	if insertion.leftover_count > 0:
		return Outcome.failure(ErrorCodes.SMELTING_INVENTORY_FULL, "Das Inventar ist voll")

	return SmeltingCraftPlan.create(recipe, insertion.holdings)


## Führt einen gültigen Plan aus: übernimmt das Inventar des Plans (Zutaten abgezogen, Ergebnis
## gebucht) und schreibt die XP dem Schmelzen gut. Lager und Account-Stats bleiben unberührt. Gibt
## den neuen Zustand und die Ereignisse zurück; der übergebene Zustand bleibt unverändert.
static func apply_smelting_craft(
	state: CraftingState, plan: SmeltingCraftPlan, game_content: GameContent
) -> CraftResult:
	var recipe := plan.recipe

	var smelting_progress := state.skills.smelting
	var xp_application := game_content.get_level_curve(Skills.SkillType.SMELTING).apply_xp(
		smelting_progress.xp, smelting_progress.level, recipe.xp_reward
	)

	var events: Array[GameEvent] = [
		GameEvent.crafted(
			Skills.SkillType.SMELTING,
			recipe.output_item_id,
			recipe.get_output_quantity(),
			recipe.xp_reward
		)
	]
	if xp_application.leveled_up:
		events.append(GameEvent.level_up(Skills.SkillType.SMELTING, xp_application.new_level))

	var skills := state.skills.with_progress(
		Skills.SkillType.SMELTING,
		SkillProgress.create(xp_application.new_level, xp_application.new_xp)
	)
	var crafted_state := CraftingState.create(
		skills,
		plan.holdings_after,
		state.account_stats,
		state.item_qualities,
		state.item_artwork_effects,
		state.quality_pity,
		state.frame_types
	)
	return CraftResult.create(crafted_state, events)

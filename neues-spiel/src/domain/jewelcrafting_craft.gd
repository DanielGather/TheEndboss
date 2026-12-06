class_name JewelcraftingCraft
extends RefCounted
## Sofortiges Herstellen beim Juwelier (PRD Juwelier 8), nach dem Muster von `SmithingCraft`. Es
## gibt keine Produktionszeit. Zwei reine Schritte, kein I/O, keine Zeit:
##   1. `plan_jewelcrafting_craft`  - ENTSCHEIDUNG: darf dieses Rezept jetzt hergestellt werden?
##      (Rezept bekannt, Level, Material, Platz im Lager)
##   2. `apply_jewelcrafting_craft` - AKTION: Material abziehen, Rahmen oder Schmuck ins Lager, XP
##      gutschreiben; bei Schmuck wird die Qualität gewürfelt (`QualityRoll`), bei einem Rahmen sein
##      Typ (`FrameTypeRoll`, PRD_Rahmen_Umrandung 3.2); der Zufallsgenerator ist ein Parameter. Nur
##      mit einem gültigen Plan aufrufbar.
## Zustand und Speichern gehören `GameState` (`craft_jewelcrafting_recipe`). Ein Rahmen zählt als
## gefertigte Ausrüstung.

## Präfix der Instanz-IDs gefertigter Stücke. Zusammen mit `equipment_crafted_count` ergibt sich
## `crafted-<n>`; `SaveData.from_dict` prüft, dass keine ID mit diesem Präfix den Zähler
## vorwegnimmt. (Bis zum Abbau des Schmiedens von Ausrüstung am 06.12.2026 an `SmithingCraft`.)
const INSTANCE_ID_PREFIX: String = "crafted-"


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

	if not Eligibility.has_enough_inputs(recipe.inputs, state.holdings.get_quantities()):
		return Outcome.failure(ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS, "Nicht genug Material")

	var holdings_without_inputs := state.holdings.with_inputs_taken(recipe.inputs, game_content)
	var addition := holdings_without_inputs.add_equipment_to_storage(
		recipe.output_item_id,
		_next_crafted_instance_id(state),
		ErrorCodes.JEWELCRAFTING_STORAGE_FULL,
		"Das Lager ist voll",
		game_content
	)
	if not addition.is_ok:
		return addition

	return JewelcraftingCraftPlan.create(recipe, (addition as HoldingsAddition).holdings)


## Führt einen gültigen Plan aus: zieht das Material ab, legt den Rahmen ins Lager, schreibt die XP
## dem Juwelier gut und zählt das gefertigte Stück. Gibt den neuen Zustand und die Ereignisse
## zurück; der übergebene Zustand bleibt unverändert.
static func apply_jewelcrafting_craft(
	state: CraftingState,
	plan: JewelcraftingCraftPlan,
	game_content: GameContent,
	rng: RandomNumberGenerator,
	forced_roll: QualityRollResult = null
) -> CraftResult:
	var recipe := plan.recipe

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
	var instance_id := _next_crafted_instance_id(state)
	var quality_roll := _roll_quality(state, recipe, game_content, rng, forced_roll)
	var crafted_state := CraftingState.create(
		skills,
		plan.holdings_after,
		AccountStats.add_crafted_equipment(state.account_stats),
		_with_rolled_quality(state.item_qualities, instance_id, quality_roll),
		_with_rolled_effect(state.item_artwork_effects, instance_id, quality_roll),
		_with_rolled_pity(state.quality_pity, quality_roll),
		_with_rolled_frame_type(state.frame_types, recipe, instance_id, game_content, rng)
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


## Würfelt die Qualität, wenn das Rezept eine bekommt (Schmuck, kein Rahmen); sonst null. Ein
## erzwungenes Ergebnis (Dev) ersetzt den Wurf. Das Level des Rezepts steht im Rezept, das des
## Berufs im Zustand vor dem Herstellen.
static func _roll_quality(
	state: CraftingState,
	recipe: JewelcraftingRecipeDef,
	game_content: GameContent,
	rng: RandomNumberGenerator,
	forced_roll: QualityRollResult
) -> QualityRollResult:
	if not QualityRoll.is_quality_recipe(recipe, game_content):
		return null
	if forced_roll != null:
		return forced_roll
	var pity_counter: int = state.quality_pity.get(Skills.SkillType.JEWELCRAFTING, 0)
	return QualityRoll.roll(
		game_content.quality_config,
		game_content.artwork_effect_pool,
		state.skills.jewelcrafting.level,
		recipe.required_level,
		pity_counter,
		rng
	)


## Normal wird nicht gespeichert (eine fehlende Instanz ist Normal).
static func _with_rolled_quality(
	item_qualities: Dictionary[String, int], instance_id: String, quality_roll: QualityRollResult
) -> Dictionary[String, int]:
	var qualities: Dictionary[String, int] = item_qualities.duplicate()
	if quality_roll != null and quality_roll.tier != ItemQuality.Tier.NORMAL:
		qualities[instance_id] = quality_roll.tier
	return qualities


static func _with_rolled_effect(
	item_artwork_effects: Dictionary[String, String],
	instance_id: String,
	quality_roll: QualityRollResult
) -> Dictionary[String, String]:
	var effects: Dictionary[String, String] = item_artwork_effects.duplicate()
	if quality_roll != null and not quality_roll.effect_id.is_empty():
		effects[instance_id] = quality_roll.effect_id
	return effects


static func _with_rolled_pity(
	quality_pity: Dictionary[Skills.SkillType, int], quality_roll: QualityRollResult
) -> Dictionary[Skills.SkillType, int]:
	var pity_counters: Dictionary[Skills.SkillType, int] = quality_pity.duplicate()
	if quality_roll != null:
		pity_counters[Skills.SkillType.JEWELCRAFTING] = quality_roll.new_pity_counter
	return pity_counters


## Ein Rahmen bekommt seinen gewürfelten Typ; Schmuck nicht.
static func _with_rolled_frame_type(
	frame_types: Dictionary[String, String],
	recipe: JewelcraftingRecipeDef,
	instance_id: String,
	game_content: GameContent,
	rng: RandomNumberGenerator
) -> Dictionary[String, String]:
	var types: Dictionary[String, String] = frame_types.duplicate()
	var output_item := game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	if output_item != null and output_item.frame != null:
		types[instance_id] = FrameTypeRoll.roll(game_content.frame_types, rng)
	return types


static func _next_crafted_instance_id(state: CraftingState) -> String:
	return "%s%d" % [INSTANCE_ID_PREFIX, state.account_stats.equipment_crafted_count]

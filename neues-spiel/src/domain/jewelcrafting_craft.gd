class_name JewelcraftingCraft
extends RefCounted
## Sofortiges Herstellen beim Juwelier (PRD Juwelier 8), nach dem Muster von `SmithingCraft`. Es
## gibt keine Produktionszeit. Zwei reine Schritte, kein I/O, keine Zeit:
##   1. `plan_jewelcrafting_craft`  - ENTSCHEIDUNG: darf dieses Rezept jetzt hergestellt werden?
##      (Rezept bekannt, freigeschaltet, Material, Platz im Lager)
##   2. `apply_jewelcrafting_craft` - AKTION: Material abziehen, Rahmen oder Schmuck ins Lager;
##      bei Schmuck wird die Qualität gewürfelt (`QualityRoll`), bei einem Rahmen sein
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
## RECIPE_LOCKED, JEWELCRAFTING_MISSING_MATERIALS, JEWELCRAFTING_STORAGE_FULL (kein
## Platz im Lager, dann wird auch kein Material verbraucht).
static func plan_jewelcrafting_craft(
	state: CraftingState, recipe_id: String, game_content: GameContent
) -> Outcome:
	var recipe := game_content.get_jewelcrafting_recipe(recipe_id)
	if recipe == null:
		return Outcome.failure(
			ErrorCodes.JEWELCRAFTING_UNKNOWN_RECIPE, "Unbekanntes Rezept: %s" % recipe_id
		)

	var lock := Eligibility.get_recipe_lock(recipe, state.dungeon_progress, state.boss_records)
	if not lock.is_ok:
		return lock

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


## Führt einen gültigen Plan aus: zieht das Material ab, legt den Rahmen ins Lager und zählt das
## gefertigte Stück. Gibt den neuen Zustand und das Ereignis zurück; der übergebene Zustand bleibt
## unverändert.
static func apply_jewelcrafting_craft(
	state: CraftingState,
	plan: JewelcraftingCraftPlan,
	game_content: GameContent,
	rng: RandomNumberGenerator,
	forced_roll: QualityRollResult = null
) -> CraftResult:
	var recipe := plan.recipe

	var events: Array[GameEvent] = [
		GameEvent.crafted(
			Skills.SkillType.JEWELCRAFTING, recipe.output_item_id, recipe.get_output_quantity()
		)
	]
	var instance_id := _next_crafted_instance_id(state)
	var quality_roll := _roll_quality(state, recipe, game_content, rng, forced_roll)
	var crafted_state := state.derive(
		plan.holdings_after,
		AccountStats.add_crafted_equipment(state.account_stats),
		_with_rolled_quality(state.item_qualities, instance_id, quality_roll),
		_with_rolled_effect(state.item_artwork_effects, instance_id, quality_roll),
		_with_rolled_pity(state.quality_pity, quality_roll),
		_with_rolled_frame_type(state.frame_types, recipe, instance_id, game_content, rng)
	)
	return CraftResult.create(crafted_state, events)


## Würfelt die Qualität, wenn das Rezept eine bekommt (Schmuck, kein Rahmen); sonst null. Ein
## erzwungenes Ergebnis (Dev) ersetzt den Wurf.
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
		game_content.quality_config, game_content.artwork_effect_pool, pity_counter, rng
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

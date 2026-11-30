class_name ItemSalvage
extends RefCounted
## Einschmelzen von Ausrüstung (PRD Einschmelzen, neu, nicht in TheIdle): Ein überflüssiges Stück
## gibt einen Teil seiner Barren und Berufs-XP zurück und dazu eine Essenz nach seiner Qualität.
## Zwei reine Schritte (Regel 5), kein I/O:
##   1. `plan_salvage`  - ENTSCHEIDUNG: Sind es Ausrüstungsstücke im Besitz, und passt alles, was
##      zurückkommt, in Taschen und Lager?
##   2. `apply_salvage` - AKTION: Besitz übernehmen, XP gutschreiben, Qualität und Effekt vergessen.
## Upgrade-Stufen und Relikte der Stücke räumt `GameState` auf (wie beim Zerstören).


## Was ein Stück dieser Art und Stufe zurückgibt. Barren und XP kommen aus dem Rezept, das das Stück
## herstellt (Schmiede oder Juwelier); ohne Rezept gibt es nur die Essenz.
static func get_yield(
	item_id: String, tier: ItemQuality.Tier, game_content: GameContent
) -> SalvageYield:
	var config := game_content.salvage_config
	var salvage_yield := SalvageYield.create_empty()
	salvage_yield.essences[config.get_essence_item_id(tier)] = 1
	var recipe := find_recipe(item_id, game_content)
	if recipe == null:
		return salvage_yield
	for recipe_input in recipe.inputs:
		var refunded := roundi(recipe_input.quantity * config.ingot_refund_share)
		if refunded > 0:
			salvage_yield.ingots[recipe_input.item_id] = refunded
	var refunded_xp := roundi(recipe.xp_reward * config.xp_refund_share)
	if refunded_xp > 0:
		salvage_yield.xp_by_skill[recipe.get_skill_type()] = refunded_xp
	return salvage_yield


## Die Stücke für das Massen-Einschmelzen (PRD Einschmelzen 3.4), in der Reihenfolge Lager, dann
## Taschen: Ausrüstung bis zur Stufe `max_tier` (Kunstwerk = alle), ohne geprägtes Relikt, ohne
## Upgrade-Stufe (außer `include_upgraded`). Nie dabei: das aktive Raster und die Fächer der
## Stationen. `kinds` sind die gewünschten Arten (Ausrüstung, Schmuck, Rahmen).
static func find_bulk_candidates(
	state: CraftingState,
	item_upgrades: Dictionary[String, int],
	relics: RelicHoldings,
	max_tier: ItemQuality.Tier,
	include_upgraded: bool,
	kinds: Array[ItemCategory.Kind],
	game_content: GameContent
) -> Array[String]:
	var entries: Array[GridItemEntry] = []
	entries.append_array(state.holdings.storage_grid)
	for container_id in state.holdings.bag_contents:
		if not ContainerIds.is_compartment(container_id):
			entries.append_array(state.holdings.bag_contents[container_id].entries)

	var candidate_ids: Array[String] = []
	for grid_entry in entries:
		var instance_id := grid_entry.instance_id
		var item := game_content.get_item(grid_entry.item_id)
		if not item is GridEquipmentItemDef or not kinds.has(ItemCategory.of(item)):
			continue
		# Stäbe tragen den Build; sie gehen nur einzeln und bewusst.
		if item is StaffItemDef:
			continue
		if ItemQuality.get_tier(state.item_qualities, instance_id) > max_tier:
			continue
		if not include_upgraded and item_upgrades.get(instance_id, 0) > 0:
			continue
		if not relics.get_sockets(instance_id).is_empty():
			continue
		candidate_ids.append(instance_id)
	return candidate_ids


## Entscheidet, ob diese Stücke eingeschmolzen werden dürfen. Erfolg ist ein `SalvagePlan`.
## Fehlschlag, in dieser Reihenfolge: SALVAGE_NOTHING_SELECTED, SALVAGE_UNKNOWN_INSTANCE,
## SALVAGE_NOT_EQUIPMENT (für das erste Stück, auf das es zutrifft) oder SALVAGE_NO_SPACE (Barren
## oder Essenz passen nicht in Taschen und Lager; dann wird nichts eingeschmolzen).
static func plan_salvage(
	state: CraftingState,
	instance_ids: Array[String],
	game_content: GameContent,
	staff_runes: StaffRunes = null
) -> Outcome:
	var unique_ids: Array[String] = []
	for instance_id in instance_ids:
		if not unique_ids.has(instance_id):
			unique_ids.append(instance_id)
	if unique_ids.is_empty():
		return Outcome.failure(
			ErrorCodes.SALVAGE_NOTHING_SELECTED, "Es ist nichts zum Einschmelzen ausgewählt."
		)

	var staff_check := StaffRules.check_may_leave(
		state.holdings, unique_ids, game_content, staff_runes
	)
	if not staff_check.is_ok:
		return staff_check

	var holdings := state.holdings
	var total_yield := SalvageYield.create_empty()
	for instance_id in unique_ids:
		var grid_entry := holdings.find_entry(instance_id)
		if grid_entry == null:
			return Outcome.failure(
				ErrorCodes.SALVAGE_UNKNOWN_INSTANCE,
				'Das Item "%s" liegt in keinem Inventar.' % instance_id
			)
		if not game_content.get_item(grid_entry.item_id) is GridEquipmentItemDef:
			return Outcome.failure(
				ErrorCodes.SALVAGE_NOT_EQUIPMENT,
				'Nur Ausrüstung lässt sich einschmelzen ("%s").' % instance_id
			)
		var tier := ItemQuality.get_tier(state.item_qualities, instance_id)
		total_yield = total_yield.plus(get_yield(grid_entry.item_id, tier, game_content))
		holdings = holdings.without_instance(instance_id)

	var returned: Dictionary[String, int] = total_yield.ingots.duplicate()
	returned.merge(total_yield.essences)
	for material_id in returned:
		var insertion := holdings.with_material_added(
			material_id, returned[material_id], game_content
		)
		if insertion.leftover_count > 0:
			return Outcome.failure(
				ErrorCodes.SALVAGE_NO_SPACE, "In Taschen und Lager ist kein Platz für die Rückgabe."
			)
		holdings = insertion.holdings
	return SalvagePlan.create(unique_ids, total_yield, holdings)


## Führt einen gültigen Plan aus: übernimmt den Besitz, schreibt die XP den Berufen gut (mit
## `LEVEL_UP`-Ereignis bei einem neuen Level) und vergisst Qualität und Kunstwerk-Effekt der
## Stücke. Der übergebene Zustand bleibt unverändert.
static func apply_salvage(
	state: CraftingState, plan: SalvagePlan, game_content: GameContent
) -> CraftResult:
	var skills := state.skills
	var events: Array[GameEvent] = []
	for skill_type in plan.total_yield.xp_by_skill:
		var progress := skills.get_progress(skill_type)
		var xp_application := game_content.get_level_curve(skill_type).apply_xp(
			progress.xp, progress.level, plan.total_yield.xp_by_skill[skill_type]
		)
		skills = skills.with_progress(
			skill_type, SkillProgress.create(xp_application.new_level, xp_application.new_xp)
		)
		if xp_application.leveled_up:
			events.append(GameEvent.level_up(skill_type, xp_application.new_level))

	var qualities: Dictionary[String, int] = state.item_qualities.duplicate()
	var effects: Dictionary[String, String] = state.item_artwork_effects.duplicate()
	for instance_id in plan.instance_ids:
		qualities.erase(instance_id)
		effects.erase(instance_id)
	var salvaged_state := CraftingState.create(
		skills,
		plan.holdings_after,
		state.account_stats,
		qualities,
		effects,
		state.quality_pity,
		state.frame_types
	)
	return CraftResult.create(salvaged_state, events)


## Das Schmiede- oder Juwelier-Rezept, das dieses Item herstellt, oder null.
static func find_recipe(item_id: String, game_content: GameContent) -> SmithingRecipeDef:
	for recipe in game_content.smithing_recipes:
		if recipe.output_item_id == item_id:
			return recipe
	for recipe in game_content.jewelcrafting_recipes:
		if recipe.output_item_id == item_id:
			return recipe
	return null

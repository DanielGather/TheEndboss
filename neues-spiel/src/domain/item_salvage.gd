class_name ItemSalvage
extends RefCounted
## Einschmelzen von Ausrüstung (PRD Einschmelzen, neu, nicht in TheIdle): Ein überflüssiges Stück
## gibt einen Teil seiner Barren zurück und dazu eine Essenz nach dem besten Tier seiner Werte
## (PRD Item-Affixe 4.10).
## Zwei reine Schritte (Regel 5), kein I/O:
##   1. `plan_salvage`  - ENTSCHEIDUNG: Sind es Ausrüstungsstücke im Besitz, und passt alles, was
##      zurückkommt, in Taschen und Lager?
##   2. `apply_salvage` - AKTION: Besitz übernehmen, Qualität und Effekt vergessen.
## Relikte und gewürfelte Werte der Stücke räumt `GameState` auf (wie beim Zerstören).


## Was ein Stück dieser Art mit diesen Werten zurückgibt (`item_affixes` null: Stab, Rahmen). Die
## Barren kommen aus dem Rezept, das das Stück herstellt (Juwelier); ohne Rezept gibt es nur die
## Essenz. Ein Unikat gibt immer die Essenz der Unikate (PRD Boss-Ressourcen und Unikate 5.1).
static func get_yield(
	item_id: String, item_affixes: ItemAffixes, game_content: GameContent
) -> SalvageYield:
	var config := game_content.salvage_config
	var salvage_yield := SalvageYield.create_empty()
	var essence_id := config.get_essence_item_id(item_affixes)
	var equipment := game_content.get_item(item_id) as GridEquipmentItemDef
	if equipment != null and equipment.is_unique():
		essence_id = config.unique_essence_item_id
	salvage_yield.essences[essence_id] = 1
	var recipe := find_recipe(item_id, game_content)
	if recipe == null:
		return salvage_yield
	for recipe_input in recipe.inputs:
		var refunded := roundi(recipe_input.quantity * config.ingot_refund_share)
		if refunded > 0:
			salvage_yield.ingots[recipe_input.item_id] = refunded
	return salvage_yield


## Die Stücke für das Massen-Einschmelzen (PRD Einschmelzen 3.4), in der Reihenfolge Lager, dann
## Taschen: Ausrüstung bis zur Stufe `max_tier` (Kunstwerk = alle), ohne geprägtes Relikt. Nie
## dabei: das aktive Raster, die Fächer der Stationen, Stäbe und Unikate (PRD Boss-Ressourcen und
## Unikate 5.1). `kinds` sind die gewünschten Arten (Ausrüstung, Schmuck, Rahmen).
static func find_bulk_candidates(
	state: CraftingState,
	relics: RelicHoldings,
	max_tier: ItemQuality.Tier,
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
		# Stäbe tragen den Build, Unikate sind selten; beide gehen nur einzeln und bewusst.
		if item is StaffItemDef or (item as GridEquipmentItemDef).is_unique():
			continue
		if ItemQuality.get_tier(state.item_qualities, instance_id) > max_tier:
			continue
		if not relics.get_sockets(instance_id).is_empty():
			continue
		candidate_ids.append(instance_id)
	return candidate_ids


## Entscheidet, ob diese Stücke eingeschmolzen werden dürfen. Erfolg ist ein `SalvagePlan`.
## Fehlschlag, in dieser Reihenfolge: SALVAGE_NOTHING_SELECTED, SALVAGE_UNKNOWN_INSTANCE,
## SALVAGE_NOT_EQUIPMENT (für das erste Stück, auf das es zutrifft) oder SALVAGE_NO_SPACE (Barren
## oder Essenz passen nicht in Taschen und Lager; dann wird nichts eingeschmolzen). Die Essenz je
## Stück kommt aus seinen Werten in `gear` (ohne Bestand oder Werte: die für Stäbe und Rahmen).
static func plan_salvage(
	state: CraftingState,
	instance_ids: Array[String],
	game_content: GameContent,
	staff_runes: StaffRunes = null,
	gear: GearAffixStore = null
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
		var item_affixes := gear.get_affixes(instance_id) if gear != null else null
		total_yield = total_yield.plus(get_yield(grid_entry.item_id, item_affixes, game_content))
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


## Führt einen gültigen Plan aus: übernimmt den Besitz und vergisst Qualität und Kunstwerk-Effekt
## der Stücke. Der übergebene Zustand bleibt unverändert.
static func apply_salvage(state: CraftingState, plan: SalvagePlan) -> CraftResult:
	var qualities: Dictionary[String, int] = state.item_qualities.duplicate()
	var effects: Dictionary[String, String] = state.item_artwork_effects.duplicate()
	for instance_id in plan.instance_ids:
		qualities.erase(instance_id)
		effects.erase(instance_id)
	var salvaged_state := state.derive(
		plan.holdings_after, state.account_stats, qualities, effects, state.frame_types
	)
	return CraftResult.create(salvaged_state, [] as Array[GameEvent])


## Das Juwelier-Rezept, das dieses Item herstellt, oder null.
static func find_recipe(item_id: String, game_content: GameContent) -> JewelcraftingRecipeDef:
	for recipe in game_content.jewelcrafting_recipes:
		if recipe.output_item_id == item_id:
			return recipe
	return null

class_name BagCollect
extends RefCounted
## „Alles einsammeln“ (Wunsch von Daniel, 24.11.2026): Holt jedes Material, das der Filter einer
## Tasche annimmt (`BagItemDef.collects_material`), aus Lager und anderen Taschen in diese Tasche;
## neue Erze sind so von selbst dabei. Essenzen bleiben liegen (sie haben ihre eigene Tasche),
## ebenso Fächer von Stationen und Taschen, die selbst einsammeln (ein zweiter Erzbeutel). Was nicht
## hineinpasst, bleibt liegen. Reine Entscheidung (Regel 5).


## Erfolg ist ein `BulkTransferPlan`. Fehlschlag: BAG_COLLECT_NOT_POSSIBLE (keine Tasche, die
## einsammelt), BAG_COLLECT_NOTHING (nichts liegt außerhalb) oder GRID_NO_SPACE.
static func plan_collect(
	holdings: ItemHoldings, bag_instance_id: String, game_content: GameContent
) -> Outcome:
	var bag_def := find_collecting_bag_def(holdings, bag_instance_id, game_content)
	if bag_def == null:
		return Outcome.failure(
			ErrorCodes.BAG_COLLECT_NOT_POSSIBLE, "Diese Tasche sammelt nichts ein."
		)
	var loose_entries := _find_loose_entries(holdings, bag_def, game_content)
	if loose_entries.is_empty():
		return Outcome.failure(
			ErrorCodes.BAG_COLLECT_NOTHING, "Außerhalb der Tasche liegt nichts zum Einsammeln."
		)

	var updated := holdings
	var moved_count := 0
	var loose_count := 0
	for loose_entry in loose_entries:
		loose_count += loose_entry.count
		var transfer := InventoryTransfer.plan_insert_into_container(
			updated, loose_entry.instance_id, bag_instance_id, game_content
		)
		if transfer.is_ok:
			updated = (transfer as TransferPlan).holdings
			moved_count += (transfer as TransferPlan).moved_count
	if moved_count == 0:
		return Outcome.failure(ErrorCodes.GRID_NO_SPACE, "In der Tasche ist kein Platz mehr.")
	return BulkTransferPlan.create(updated, moved_count, loose_count - moved_count)


## Die Definition dieser Tasche, wenn sie etwas einsammelt, sonst null.
static func find_collecting_bag_def(
	holdings: ItemHoldings, bag_instance_id: String, game_content: GameContent
) -> BagItemDef:
	var bag_entry := holdings.find_entry(bag_instance_id)
	if bag_entry == null:
		return null
	var bag_def := game_content.get_item(bag_entry.item_id) as BagItemDef
	return null if bag_def == null or not bag_def.collects_material else bag_def


static func _find_loose_entries(
	holdings: ItemHoldings, bag_def: BagItemDef, game_content: GameContent
) -> Array[GridItemEntry]:
	var candidates: Array[GridItemEntry] = holdings.storage_grid.duplicate()
	for container_id in holdings.bag_contents:
		if ContainerIds.is_compartment(container_id):
			continue
		if find_collecting_bag_def(holdings, container_id, game_content) == null:
			candidates.append_array(holdings.get_bag_entries(container_id))
	var loose_entries: Array[GridItemEntry] = []
	for candidate in candidates:
		if _collects(bag_def, candidate.item_id, game_content):
			loose_entries.append(candidate)
	return loose_entries


static func _collects(bag_def: BagItemDef, item_id: String, game_content: GameContent) -> bool:
	var material := game_content.get_item(item_id) as StackableItemDef
	if material == null or not bag_def.container_def.accepts(material):
		return false
	var essence_config := game_content.essence_config
	return essence_config == null or essence_config.get_essence(item_id) == null

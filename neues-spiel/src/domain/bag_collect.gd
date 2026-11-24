class_name BagCollect
extends RefCounted
## „Erz einsammeln“ (Wunsch von Daniel, 24.11.2026): Holt alle Stapel, die eine Tasche einsammelt
## (`BagItemDef.collect_item_ids`), aus Lager und anderen Taschen in diese Tasche. Fächer von
## Stationen bleiben unberührt, ebenso Taschen, die dasselbe selbst einsammeln (ein zweiter
## Erzbeutel). Was nicht hineinpasst, bleibt liegen. Reine Entscheidung (Regel 5).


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
	var loose_entries := _find_loose_entries(holdings, bag_def.collect_item_ids, game_content)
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
	return null if bag_def == null or bag_def.collect_item_ids.is_empty() else bag_def


static func _find_loose_entries(
	holdings: ItemHoldings, item_ids: Array[String], game_content: GameContent
) -> Array[GridItemEntry]:
	var loose_entries: Array[GridItemEntry] = []
	for storage_entry in holdings.storage_grid:
		if item_ids.has(storage_entry.item_id):
			loose_entries.append(storage_entry)
	for container_id in holdings.bag_contents:
		if ContainerIds.is_compartment(container_id):
			continue
		var other_bag := find_collecting_bag_def(holdings, container_id, game_content)
		for bag_entry in holdings.get_bag_entries(container_id):
			if not item_ids.has(bag_entry.item_id):
				continue
			if other_bag == null or not other_bag.collect_item_ids.has(bag_entry.item_id):
				loose_entries.append(bag_entry)
	return loose_entries

class_name EssenceMerge
extends RefCounted
## Essenzen zusammenführen (PRD Essenzen 3, neu): Je zwei gleiche Essenzen werden zu einer
## der nächsten Stufe, nur in der Essenz-Tasche (`EssenceConfig.merge_bag_item_id`). Das
## Ergebnis kommt in dieselbe Tasche, was dort keinen Platz findet ins Lager; passt es
## nirgends hin, passiert nichts. Reine Entscheidung (Regel 5): Der Plan trägt den Besitz
## danach, `GameState` übernimmt ihn.


## Zieht man den Stapel `source_id` auf den gleichen Stapel `target_id`: Aus allen Stück beider
## Stapel werden so viele Paare wie möglich, ein ungerader Rest bleibt am Ziel liegen (3 + 2 kleine
## -> 2 mittlere + 1 kleine). Erfolg ist ein `EssenceMergePlan`. Fehlschlag:
## ESSENCE_MERGE_NOT_POSSIBLE (nicht zwei Stapel derselben Essenz in derselben Essenz-Tasche),
## ESSENCE_MERGE_TOP_TIER (die höchste Stufe stapelt sich nur) oder ESSENCE_MERGE_NO_SPACE.
static func plan_merge(
	holdings: ItemHoldings, source_id: String, target_id: String, game_content: GameContent
) -> Outcome:
	var source := holdings.find_entry(source_id)
	var target := holdings.find_entry(target_id)
	var bag_id := holdings.find_container_id(target_id)
	var essence := _find_essence(target, game_content)
	if (
		source == null
		or essence == null
		or source_id == target_id
		or source.item_id != target.item_id
		or holdings.find_container_id(source_id) != bag_id
		or not _is_merge_bag(holdings, bag_id, game_content)
	):
		return Outcome.failure(
			ErrorCodes.ESSENCE_MERGE_NOT_POSSIBLE, "Nur zwei gleiche Essenzen in der Essenz-Tasche."
		)
	if essence.next_item_id.is_empty():
		return _top_tier_failure()

	var total := source.count + target.count
	var bag := _get_container(holdings, bag_id, game_content).without_entry(source_id)
	bag = bag.without_entry(target_id)
	if total % 2 > 0:
		var with_rest: Array[GridItemEntry] = bag.entries.duplicate()
		with_rest.append(target.with_count(1))
		bag = ItemContainer.create(bag.container_def, with_rest)
	return _place_result(
		holdings.with_bag_entries(bag_id, bag.entries),
		bag_id,
		essence.next_item_id,
		int(total / 2.0),
		game_content
	)


## "Alles zusammenführen" (PRD Essenzen 7, Frage 4): in dieser Essenz-Tasche von der kleinsten Stufe
## zur größten alle Paare, so dass neu entstandene Essenzen gleich mitzählen. Erfolg ist ein
## `EssenceMergePlan`. Fehlschlag: ESSENCE_MERGE_NOT_POSSIBLE (keine Essenz-Tasche),
## ESSENCE_MERGE_NOTHING (kein Paar) oder ESSENCE_MERGE_NO_SPACE.
static func plan_merge_all(
	holdings: ItemHoldings, bag_id: String, game_content: GameContent
) -> Outcome:
	if not _is_merge_bag(holdings, bag_id, game_content):
		return Outcome.failure(
			ErrorCodes.ESSENCE_MERGE_NOT_POSSIBLE, "Zusammenführen geht nur in der Essenz-Tasche."
		)
	var updated := holdings
	var created: Dictionary[String, int] = {}
	for essence in game_content.essence_config.essences:
		if essence.next_item_id.is_empty():
			continue
		var bag := _get_container(updated, bag_id, game_content)
		var pairs := int(bag.count_of(essence.item_id) / 2.0)
		if pairs == 0:
			continue
		updated = updated.with_bag_entries(
			bag_id, bag.take(essence.item_id, pairs * 2).container.entries
		)
		var step := _place_result(updated, bag_id, essence.next_item_id, pairs, game_content)
		if not step.is_ok:
			return step
		var step_plan := step as EssenceMergePlan
		updated = step_plan.holdings_after
		created[essence.next_item_id] = created.get(essence.next_item_id, 0) + pairs
	if created.is_empty():
		return Outcome.failure(
			ErrorCodes.ESSENCE_MERGE_NOTHING, "In der Tasche liegen keine zwei gleichen Essenzen."
		)
	return EssenceMergePlan.create(updated, created)


## Legt `count` Stück der größeren Essenz erst in die Tasche, den Rest ins Lager.
static func _place_result(
	holdings: ItemHoldings,
	bag_id: String,
	result_item_id: String,
	count: int,
	game_content: GameContent
) -> Outcome:
	var id_source := InstanceIdSource.create(
		ItemHoldings.STACK_ID_PREFIX.trim_suffix("-"), holdings.next_stack_number
	)
	var bag_insertion := _get_container(holdings, bag_id, game_content).insert_entry(
		GridItemEntry.create(id_source.next_id(), result_item_id, 0, 0, 0, false, count),
		game_content,
		id_source
	)
	var updated := holdings.with_bag_entries(bag_id, bag_insertion.container.entries)
	var leftover := bag_insertion.leftover_count
	if leftover > 0:
		var storage_insertion := (
			_get_container(updated, ContainerIds.STORAGE, game_content)
			. insert_entry(
				GridItemEntry.create(id_source.next_id(), result_item_id, 0, 0, 0, false, leftover),
				game_content,
				id_source
			)
		)
		if storage_insertion.leftover_count > 0:
			return Outcome.failure(
				ErrorCodes.ESSENCE_MERGE_NO_SPACE, "Für die größere Essenz ist nirgends Platz."
			)
		updated = updated.with_storage_grid(storage_insertion.container.entries)
	var created: Dictionary[String, int] = {result_item_id: count}
	return EssenceMergePlan.create(updated.with_next_stack_number(id_source.next_counter), created)


static func _top_tier_failure() -> Outcome:
	return Outcome.failure(
		ErrorCodes.ESSENCE_MERGE_TOP_TIER,
		"Die höchste Essenz lässt sich nicht weiter zusammenführen."
	)


static func _find_essence(grid_entry: GridItemEntry, game_content: GameContent) -> EssenceDef:
	if grid_entry == null or game_content.essence_config == null:
		return null
	return game_content.essence_config.get_essence(grid_entry.item_id)


static func _is_merge_bag(
	holdings: ItemHoldings, bag_id: String, game_content: GameContent
) -> bool:
	if game_content.essence_config == null:
		return false
	var bag_entry := holdings.find_entry(bag_id)
	return bag_entry != null and bag_entry.item_id == game_content.essence_config.merge_bag_item_id


static func _get_container(
	holdings: ItemHoldings, container_id: String, game_content: GameContent
) -> ItemContainer:
	return ItemContainer.create(
		holdings.get_container_def(container_id, game_content),
		holdings.get_container_entries(container_id)
	)

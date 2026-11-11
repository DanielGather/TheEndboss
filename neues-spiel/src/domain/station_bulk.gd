class_name StationBulk
extends RefCounted
## Die zwei Übergaben im Großen, die jede Station kennt: alles Passende in die Eingabe legen
## ("Alles Erz einfüllen", "Barren einfüllen") und die Ausgabe leeren ("Ausgabe → Lager"). Reine
## Entscheidungen im Muster `plan_*` (Regel 5); Erfolg ist ein `BulkTransferPlan`. Die Fehlercodes
## und -texte der Station gibt der Aufrufer mit, damit jede Station ihre eigenen Meldungen hat.


## Legt alle losen Stapel aus Lager und Taschen, die der Filter der Eingabe annimmt, in die
## Eingabe. Passt nicht alles hinein, bleibt der Rest liegen. Fehlschlag: `none_code` (nirgends ein
## passender Stapel) oder `full_code` (die Eingabe nimmt keinen mehr an).
static func plan_fill_input(
	holdings: ItemHoldings,
	bays: StationBays,
	game_content: GameContent,
	none_failure: Outcome,
	full_failure: Outcome
) -> Outcome:
	var input_def := holdings.get_container_def(bays.input_id, game_content)
	var stack_ids := _find_loose_stack_ids(holdings, input_def, game_content)
	if stack_ids.is_empty():
		return none_failure

	var updated := holdings
	var moved_count := 0
	for stack_id in stack_ids:
		var transfer := InventoryTransfer.plan_insert_into_container(
			updated, stack_id, bays.input_id, game_content
		)
		if transfer.is_ok:
			updated = (transfer as TransferPlan).holdings
			moved_count += (transfer as TransferPlan).moved_count
	if moved_count == 0:
		return full_failure
	return BulkTransferPlan.create(updated, moved_count)


## Leert die Ausgabe: Material geht in passende Taschen, dann ins Lager (wie Beute), Ausrüstung an
## die erste freie Stelle im Lager (mit ihrer Instanz-ID, daran hängen Qualität und Upgrade). Was
## nirgends Platz findet, bleibt in der Ausgabe. Fehlschlag: `empty_failure` (nichts darin) oder
## `no_space_failure` (nicht ein Stück fand Platz).
static func plan_empty_output(
	holdings: ItemHoldings,
	bays: StationBays,
	game_content: GameContent,
	empty_failure: Outcome,
	no_space_failure: Outcome
) -> Outcome:
	var output_entries := holdings.get_container_entries(bays.output_id)
	if output_entries.is_empty():
		return empty_failure

	var updated := holdings
	var moved_count := 0
	for output_entry in output_entries:
		var item := game_content.get_item(output_entry.item_id)
		if item is StackableItemDef:
			var insertion := updated.with_material_added(
				output_entry.item_id, output_entry.count, game_content
			)
			moved_count += output_entry.count - insertion.leftover_count
			updated = _with_output_stack_reduced(
				insertion.holdings, bays.output_id, output_entry, insertion.leftover_count
			)
			continue
		var transfer := InventoryTransfer.plan_insert_into_container(
			updated, output_entry.instance_id, ContainerIds.STORAGE, game_content
		)
		if transfer.is_ok:
			updated = (transfer as TransferPlan).holdings
			moved_count += 1
	if moved_count == 0:
		return no_space_failure
	return BulkTransferPlan.create(updated, moved_count)


## Die Stapel in Lager und Taschen (nicht in Fächern), die der Filter annimmt.
static func _find_loose_stack_ids(
	holdings: ItemHoldings, container_def: ContainerDef, game_content: GameContent
) -> Array[String]:
	var stack_ids: Array[String] = []
	var loose_entries: Array[GridItemEntry] = []
	loose_entries.append_array(holdings.storage_grid)
	for container_id in holdings.bag_contents:
		if not ContainerIds.is_compartment(container_id):
			loose_entries.append_array(holdings.get_bag_entries(container_id))
	for loose_entry in loose_entries:
		var item := game_content.get_item(loose_entry.item_id)
		if item is StackableItemDef and container_def.accepts(item):
			stack_ids.append(loose_entry.instance_id)
	return stack_ids


static func _with_output_stack_reduced(
	holdings: ItemHoldings, output_id: String, output_entry: GridItemEntry, remaining_count: int
) -> ItemHoldings:
	var output_entries: Array[GridItemEntry] = []
	for container_entry in holdings.get_container_entries(output_id):
		if container_entry.instance_id != output_entry.instance_id:
			output_entries.append(container_entry)
		elif remaining_count > 0:
			output_entries.append(container_entry.with_count(remaining_count))
	return holdings.with_container_entries(output_id, output_entries)

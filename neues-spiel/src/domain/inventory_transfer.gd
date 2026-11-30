class_name InventoryTransfer
extends RefCounted
## Übergaben zwischen den Containern des Besitzes (PRD Inventar 4.3 und 4.4): ein Item auf eine
## Tasche ziehen (es kommt an die erste freie Stelle darin), Stapel zusammenlegen und Shift + Klick
## (schnell verschieben). Reine Entscheidungen im Muster `plan_*` (Regel 5): Der Besitz im Eingang
## bleibt unverändert, Erfolg ist ein `TransferPlan` mit dem Besitz danach; ein Fehlschlag ist ein
## `Outcome.failure()` mit Code und Meldung. Zustand und Speichern gehören `GameState`.
##
## Stapel: Wandert ein Stapel nur teilweise (das Ziel hat nicht genug Platz), bleibt der Rest am
## Ursprungsort (`TransferPlan.leftover_count`). Ausrüstung wandert ganz oder gar nicht und behält
## ihre Instanz-ID (Qualität und Upgrade hängen daran); neue Stapel bekommen neue IDs
## (`ItemHoldings.next_stack_number`).

const _ERROR_MESSAGES: Dictionary[String, String] = {
	ErrorCodes.GRID_ITEM_NOT_FOUND: "Dieses Item liegt in keinem Inventar.",
	ErrorCodes.GRID_UNKNOWN_CONTAINER: "Diese Tasche gibt es nicht.",
	ErrorCodes.GRID_CONTAINER_REJECTS_ITEM: "Dieses Fach nimmt das Item nicht an.",
	ErrorCodes.GRID_NO_SPACE: "Im Raster ist kein Platz mehr für dieses Item.",
	ErrorCodes.TRANSFER_SAME_CONTAINER: "Das Item liegt schon dort.",
	ErrorCodes.STACK_MERGE_INVALID: "Diese Stapel lassen sich nicht zusammenlegen.",
	ErrorCodes.QUICK_MOVE_NO_PLACE: "Kein passender Platz in offenen Fenstern.",
}


## Legt die Instanz an die erste freie Stelle des Containers `target_container_id` (die Tasche, auf
## die der Spieler sie gezogen hat, das Lager, das aktive Raster). Stapel füllen erst vorhandene
## Stapel auf. Fehlschlag, in dieser Reihenfolge: GRID_ITEM_NOT_FOUND, TRANSFER_SAME_CONTAINER (das
## Item liegt schon dort), GRID_UNKNOWN_CONTAINER, GRID_CONTAINER_REJECTS_ITEM (Filter),
## GRID_NO_SPACE (nicht ein Stück passt hinein).
static func plan_insert_into_container(
	holdings: ItemHoldings,
	instance_id: String,
	target_container_id: String,
	game_content: GameContent
) -> Outcome:
	var source_entry := holdings.find_entry(instance_id)
	if source_entry == null:
		return _failure(ErrorCodes.GRID_ITEM_NOT_FOUND)
	var source_container_id := holdings.find_container_id(instance_id)
	if source_container_id == target_container_id:
		return _failure(ErrorCodes.TRANSFER_SAME_CONTAINER)

	var station_def := _find_station_def(holdings, target_container_id, game_content)
	if station_def != null:
		return _plan_insert_into_station(
			holdings, instance_id, target_container_id, station_def, game_content
		)

	var target_def := holdings.get_container_def(target_container_id, game_content)
	if target_def == null:
		return _failure(ErrorCodes.GRID_UNKNOWN_CONTAINER)
	var item := game_content.get_item(source_entry.item_id)
	if item == null or not target_def.accepts(item):
		return _failure(ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)
	var staff_check := StaffRules.check_enters_container(
		holdings, source_entry, target_container_id, game_content
	)
	if not staff_check.is_ok:
		return staff_check

	var id_source := InstanceIdSource.create(
		ItemHoldings.STACK_ID_PREFIX.trim_suffix("-"), holdings.next_stack_number
	)
	var inserted_id := source_entry.instance_id
	if item is StackableItemDef:
		inserted_id = id_source.next_id()
	var insertion := (
		ItemContainer
		. create(target_def, holdings.get_container_entries(target_container_id))
		. insert_entry(
			GridItemEntry.create(
				inserted_id, source_entry.item_id, 0, 0, 0, false, source_entry.count
			),
			game_content,
			id_source
		)
	)
	if insertion.leftover_count >= source_entry.count:
		return _failure(ErrorCodes.GRID_NO_SPACE)

	var holdings_after := holdings.with_container_entries(
		target_container_id, insertion.container.entries
	)
	holdings_after = _with_source_reduced(
		holdings_after, source_container_id, source_entry, insertion.leftover_count
	)
	return TransferPlan.create(
		holdings_after.with_next_stack_number(id_source.next_counter),
		target_container_id,
		source_entry.item_id,
		source_entry.count - insertion.leftover_count,
		insertion.leftover_count
	)


## Ein Item auf eine Station gezogen (oder per Shift + Klick in ihr offenes Fenster geschickt): Es
## kommt in das erste Fach, das Shift + Klick annimmt (Eingabe, Zusatz) und sein Filter durchlässt
## und in dem Platz ist. Fehlschlag: GRID_CONTAINER_REJECTS_ITEM, wenn kein Fach es annimmt, sonst
## der Fehler des letzten Fachs, das es annahm (GRID_NO_SPACE).
static func _plan_insert_into_station(
	holdings: ItemHoldings,
	instance_id: String,
	station_instance_id: String,
	station_def: StationItemDef,
	game_content: GameContent
) -> Outcome:
	var failure := _failure(ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)
	for compartment in station_def.compartments:
		if not compartment.accepts_quick_move():
			continue
		var plan := plan_insert_into_container(
			holdings,
			instance_id,
			ContainerIds.of_compartment(station_instance_id, compartment.id),
			game_content
		)
		if plan.is_ok:
			return plan
		if plan.code == ErrorCodes.GRID_NO_SPACE:
			failure = plan
	return failure


## Die Definition der Station, wenn dieser Container-Name die Instanz einer Station im Lager ist.
static func _find_station_def(
	holdings: ItemHoldings, container_id: String, game_content: GameContent
) -> StationItemDef:
	if holdings.find_container_id(container_id) != ContainerIds.STORAGE:
		return null
	var station_entry := holdings.find_entry(container_id)
	return game_content.get_item(station_entry.item_id) as StationItemDef


## Legt den Stapel `source_id` auf den Stapel `target_id` desselben Materials, soweit dessen
## Stapelgröße es erlaubt. Fehlschlag: GRID_ITEM_NOT_FOUND oder STACK_MERGE_INVALID (nicht dasselbe
## Material, derselbe Stapel, kein Material oder der Zielstapel ist voll).
static func plan_merge_stacks(
	holdings: ItemHoldings, source_id: String, target_id: String, game_content: GameContent
) -> Outcome:
	var source_entry := holdings.find_entry(source_id)
	var target_entry := holdings.find_entry(target_id)
	if source_entry == null or target_entry == null:
		return _failure(ErrorCodes.GRID_ITEM_NOT_FOUND)
	if source_id == target_id or source_entry.item_id != target_entry.item_id:
		return _failure(ErrorCodes.STACK_MERGE_INVALID)
	var stackable_item := game_content.get_item(source_entry.item_id) as StackableItemDef
	if stackable_item == null or target_entry.count >= stackable_item.stack_max:
		return _failure(ErrorCodes.STACK_MERGE_INVALID)

	var moved_count := mini(source_entry.count, stackable_item.stack_max - target_entry.count)
	var target_container_id := holdings.find_container_id(target_id)
	var target_entries: Array[GridItemEntry] = []
	for container_entry in holdings.get_container_entries(target_container_id):
		if container_entry.instance_id == target_id:
			target_entries.append(container_entry.with_count(container_entry.count + moved_count))
		else:
			target_entries.append(container_entry)
	var holdings_after := holdings.with_container_entries(target_container_id, target_entries)
	holdings_after = _with_source_reduced(
		holdings_after,
		holdings.find_container_id(source_id),
		source_entry,
		source_entry.count - moved_count
	)
	return TransferPlan.create(
		holdings_after,
		target_container_id,
		source_entry.item_id,
		moved_count,
		source_entry.count - moved_count
	)


## Shift + Klick (PRD Inventar 4.4). Ein Item im Lager wandert in das erste der offenen Fenster
## (`open_bag_ids`, das oberste zuerst), das es annimmt; nimmt keines es an und gehört es ins aktive
## Raster (Ausrüstung, Schmuck, Rahmen), geht es dorthin. Ein Item woanders (Tasche, aktives
## Raster) wandert ins Lager. Fehlschlag: GRID_ITEM_NOT_FOUND, QUICK_MOVE_NO_PLACE (im Lager:
## nirgends ein passender Platz) oder der Fehler der Übergabe ins Lager (GRID_NO_SPACE).
static func plan_quick_move(
	holdings: ItemHoldings,
	instance_id: String,
	open_bag_ids: Array[String],
	game_content: GameContent
) -> Outcome:
	var source_container_id := holdings.find_container_id(instance_id)
	if source_container_id.is_empty():
		return _failure(ErrorCodes.GRID_ITEM_NOT_FOUND)
	if source_container_id != ContainerIds.STORAGE:
		return plan_insert_into_container(holdings, instance_id, ContainerIds.STORAGE, game_content)

	var targets: Array[String] = []
	for bag_id in open_bag_ids:
		if bag_id != instance_id:
			targets.append(bag_id)
	targets.append(ContainerIds.ACTIVE)
	for target_container_id in targets:
		var plan := plan_insert_into_container(
			holdings, instance_id, target_container_id, game_content
		)
		if plan.is_ok:
			return plan
		if plan.code == ErrorCodes.STAFF_ALREADY_ACTIVE:
			return plan
	if game_content.get_item(holdings.find_entry(instance_id).item_id) is RelicItemDef:
		return InventoryGrid.relic_only_minted(game_content)
	return _failure(ErrorCodes.QUICK_MOVE_NO_PLACE)


## Der Besitz, in dem `source_entry` (in seinem Container) nur noch `remaining_count` Stück hält;
## bei 0 verschwindet der Eintrag.
static func _with_source_reduced(
	holdings: ItemHoldings,
	source_container_id: String,
	source_entry: GridItemEntry,
	remaining_count: int
) -> ItemHoldings:
	var source_entries: Array[GridItemEntry] = []
	for container_entry in holdings.get_container_entries(source_container_id):
		if container_entry.instance_id != source_entry.instance_id:
			source_entries.append(container_entry)
		elif remaining_count > 0:
			source_entries.append(container_entry.with_count(remaining_count))
	return holdings.with_container_entries(source_container_id, source_entries)


static func _failure(error_code: String) -> Outcome:
	return Outcome.failure(error_code, _ERROR_MESSAGES[error_code])

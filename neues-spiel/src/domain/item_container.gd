class_name ItemContainer
extends RefCounted
## Ein Raster mit Filter und Stapeln (PRD Inventar 7.2, `item_container.gd`): das Lager, das aktive
## Raster, das Innere einer Tasche. Reine Logik ohne Oberfläche. Wie `GridItemEntry` ist ein
## `ItemContainer` ein Wertobjekt: Jede Änderung (`insert_entry`, `take`, `without_entry`) gibt
## einen neuen Container zurück, der alte bleibt wie er ist. Die Platzsuche übernimmt
## `InventoryGrid` (Formen, Drehung), der Filter kommt aus der `ContainerDef`, die Stapelgröße aus
## `StackableItemDef.stack_max`.
##
## Stapel: Material mit gleicher Item-ID füllt zuerst vorhandene Stapel auf (in der Reihenfolge der
## Einträge), dann legt es neue Stapel an der ersten freien Stelle an (von oben links, auch
## gedreht). Passt nicht alles hinein, bleibt der Rest übrig (`ContainerInsertion.leftover_count`).

## Größe und Filter dieses Containers.
var container_def: ContainerDef
## Die Einträge im Container.
var entries: Array[GridItemEntry] = []


static func create(def: ContainerDef, container_entries: Array[GridItemEntry]) -> ItemContainer:
	assert(def != null, "Ein Container braucht seine ContainerDef.")
	var container := ItemContainer.new()
	container.container_def = def
	container.entries = container_entries
	return container


func get_size() -> Vector2i:
	return container_def.size


## Lässt der Filter dieses Item durch (Kategorie, ID, Taschen und Stationen nur im Lager)?
func accepts(item: ItemDef) -> bool:
	return container_def.accepts(item)


## Wie viele Stück dieser Item-ID im Container liegen (alle Stapel zusammen).
func count_of(item_id: String) -> int:
	var total := 0
	for container_entry in entries:
		if container_entry.item_id == item_id:
			total += container_entry.count
	return total


## Wie viele Felder die Einträge belegen ("Belegt X / Y Felder").
func count_occupied_cells(game_content: GameContent) -> int:
	return InventoryGrid.count_occupied_cells(
		entries, game_content.get_item_shapes_by_item_id(), container_def.frames_as_outline
	)


## Der Eintrag mit dieser Instanz-ID, oder null.
func find_entry(instance_id: String) -> GridItemEntry:
	for container_entry in entries:
		if container_entry.instance_id == instance_id:
			return container_entry
	return null


## Passt dieser Eintrag (ganz) in den Container? Die Vorschau "passt / passt nicht" beim Ziehen.
func can_fit(new_entry: GridItemEntry, game_content: GameContent) -> bool:
	var trial_ids := InstanceIdSource.create("trial", 0)
	return insert_entry(new_entry, game_content, trial_ids).leftover_count == 0


## Legt den Eintrag in den Container. Material füllt erst vorhandene Stapel auf, der Rest bekommt
## neue Stapel (der erste behält die ID des Eintrags, weitere bekommen IDs aus `id_source`); alles
## andere belegt die erste freie Stelle (gedreht, wenn es nur so passt). Ein Item, das der Filter
## nicht annimmt, bleibt komplett übrig. Ändert nichts am Container selbst.
func insert_entry(
	new_entry: GridItemEntry, game_content: GameContent, id_source: InstanceIdSource
) -> ContainerInsertion:
	var item := game_content.get_item(new_entry.item_id)
	if item == null or not accepts(item):
		return ContainerInsertion.create(self, new_entry.count)

	var shapes := game_content.get_item_shapes_by_item_id()
	var updated_entries: Array[GridItemEntry] = entries.duplicate()
	var remaining := new_entry.count
	if item is StackableItemDef:
		remaining = _fill_existing_stacks(updated_entries, item as StackableItemDef, remaining)

	var next_instance_id := new_entry.instance_id
	var is_first_new_stack := true
	var stack_size := _get_stack_size(item)
	while remaining > 0:
		var placement := InventoryGrid.find_first_fit(
			updated_entries,
			container_def.size,
			shapes,
			new_entry.item_id,
			container_def.frames_as_outline
		)
		if placement == null:
			break
		if not is_first_new_stack:
			next_instance_id = id_source.next_id()
		is_first_new_stack = false
		var stack_count := mini(remaining, stack_size)
		updated_entries.append(
			GridItemEntry.create(
				next_instance_id,
				new_entry.item_id,
				placement.column,
				placement.row,
				placement.rotation_quarter_turns,
				false,
				stack_count
			)
		)
		remaining -= stack_count
	return ContainerInsertion.create(
		ItemContainer.create(container_def, updated_entries), remaining
	)


## Nimmt bis zu `wanted_count` Stück dieser Item-ID heraus, aus den kleinsten Stapeln zuerst (das
## gibt Felder frei). Leere Stapel verschwinden. Ändert nichts am Container selbst.
func take(item_id: String, wanted_count: int) -> ContainerTake:
	var taking_order: Array[GridItemEntry] = []
	for container_entry in entries:
		if container_entry.item_id == item_id:
			taking_order.append(container_entry)
	taking_order.sort_custom(
		func(first: GridItemEntry, second: GridItemEntry) -> bool: return first.count < second.count
	)

	var remaining := wanted_count
	var emptied_ids: Dictionary[String, bool] = {}
	var reduced_entries: Dictionary[String, GridItemEntry] = {}
	for stack in taking_order:
		if remaining <= 0:
			break
		var taken_from_stack := mini(remaining, stack.count)
		remaining -= taken_from_stack
		if taken_from_stack == stack.count:
			emptied_ids[stack.instance_id] = true
		else:
			reduced_entries[stack.instance_id] = stack.with_count(stack.count - taken_from_stack)

	var updated_entries: Array[GridItemEntry] = []
	for container_entry in entries:
		if emptied_ids.has(container_entry.instance_id):
			continue
		updated_entries.append(reduced_entries.get(container_entry.instance_id, container_entry))
	return ContainerTake.create(
		ItemContainer.create(container_def, updated_entries), wanted_count - remaining
	)


## Derselbe Container ohne den Eintrag mit dieser Instanz-ID (es gibt sie nicht = unverändert).
func without_entry(instance_id: String) -> ItemContainer:
	var updated_entries: Array[GridItemEntry] = []
	for container_entry in entries:
		if container_entry.instance_id != instance_id:
			updated_entries.append(container_entry)
	return ItemContainer.create(container_def, updated_entries)


## Füllt die vorhandenen Stapel dieses Items bis zur Stapelgröße auf und gibt zurück, wie viel
## übrig ist. Ersetzt die aufgefüllten Einträge in `updated_entries`.
func _fill_existing_stacks(
	updated_entries: Array[GridItemEntry], item: StackableItemDef, wanted_count: int
) -> int:
	var remaining := wanted_count
	for index in updated_entries.size():
		var stack := updated_entries[index]
		if remaining <= 0:
			break
		if stack.item_id != item.id or stack.count >= item.stack_max:
			continue
		var added_count := mini(remaining, item.stack_max - stack.count)
		updated_entries[index] = stack.with_count(stack.count + added_count)
		remaining -= added_count
	return remaining


## Wie viel auf ein Feld passt: bei Material die Stapelgröße, sonst 1.
func _get_stack_size(item: ItemDef) -> int:
	if item is StackableItemDef:
		return (item as StackableItemDef).stack_max
	return 1

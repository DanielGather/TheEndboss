class_name ItemHoldings
extends RefCounted
## Alles, was der Spieler besitzt: das aktive Raster, das Lager und der Inhalt jeder Tasche (PRD
## Inventar 4, 6). Es gibt kein eigenes Mengen-Inventar mehr; Material liegt als Stapel in einem der
## Raster, und wie viel man davon hat, ergibt sich aus den Stapeln (`count_of`). Wie die anderen
## Wertobjekte wird ein `ItemHoldings` nie verändert: `with_*` gibt ein neues zurück, nicht
## geänderte Teile sind dieselben Listen.
##
## Beute und Ergebnisse des Schmelzens (Material) legt `with_material_added` ab: erst in passende
## Taschen (die mit dem engsten Filter zuerst, bei gleichem Filter in der Reihenfolge im Lager),
## dann ins Lager. Material verbrauchen (`with_taken`) holt es aus den Taschen und dann aus dem
## Lager. Ausrüstung legen die Aufrufer selbst ins Lager (`storage_grid`).

## Präfix der IDs neuer Stapel (`stack-<n>`).
const STACK_ID_PREFIX: String = "stack-"
## Wie viele einzeln genannte Items eine erlaubte Kategorie beim Vergleich der Filter zählt (eine
## Kategorie ist immer breiter als jede Liste einzelner Items).
const _CATEGORY_WIDTH: int = 1000

## Items im aktiven Raster (zählen für die Charakterwerte).
var active_grid: Array[GridItemEntry] = []
## Items im Lager (auch die Taschen selbst).
var storage_grid: Array[GridItemEntry] = []
## Inhalt der Taschen (Instanz-ID der Tasche -> Inhalt). Eine leere Tasche hat keinen Eintrag.
var bag_contents: Dictionary[String, BagContents] = {}
## Nummer der nächsten Stapel-ID (`stack-<n>`); sie sinkt nie, damit IDs nie doppelt vorkommen.
var next_stack_number: int = 0
## Zusätzliche Zeilen der Container (abgeleitet, nie gespeichert; `ContainerGrowth.apply_to`).
var growth: ContainerGrowth = ContainerGrowth.create_empty()


static func create(
	active_entries: Array[GridItemEntry],
	storage_entries: Array[GridItemEntry],
	contents_by_bag_id: Dictionary[String, BagContents] = {},
	next_stack: int = 0,
	container_growth: ContainerGrowth = null
) -> ItemHoldings:
	assert(next_stack >= 0, "Der Zähler der Stapel-IDs ist nie negativ: %d" % next_stack)
	var holdings := ItemHoldings.new()
	holdings.active_grid = active_entries
	holdings.storage_grid = storage_entries
	holdings.bag_contents = contents_by_bag_id
	holdings.next_stack_number = next_stack
	if container_growth != null:
		holdings.growth = container_growth
	return holdings


## Ein Bestand ohne Items.
static func create_empty() -> ItemHoldings:
	return ItemHoldings.create([], [])


func with_active_grid(new_active_grid: Array[GridItemEntry]) -> ItemHoldings:
	return ItemHoldings.create(
		new_active_grid, storage_grid, bag_contents, next_stack_number, growth
	)


func with_storage_grid(new_storage_grid: Array[GridItemEntry]) -> ItemHoldings:
	return ItemHoldings.create(
		active_grid, new_storage_grid, bag_contents, next_stack_number, growth
	)


func with_next_stack_number(new_next_stack: int) -> ItemHoldings:
	return ItemHoldings.create(active_grid, storage_grid, bag_contents, new_next_stack, growth)


## Mit diesen Einträgen im Innenraster der Tasche. Eine leere Liste lässt den Eintrag der Tasche
## verschwinden.
func with_bag_entries(bag_instance_id: String, new_entries: Array[GridItemEntry]) -> ItemHoldings:
	var updated_contents: Dictionary[String, BagContents] = bag_contents.duplicate()
	if new_entries.is_empty():
		updated_contents.erase(bag_instance_id)
	else:
		updated_contents[bag_instance_id] = BagContents.create(bag_instance_id, new_entries)
	return ItemHoldings.create(
		active_grid, storage_grid, updated_contents, next_stack_number, growth
	)


## Die Einträge im Innenraster dieser Tasche (leer, wenn nichts drin liegt).
func get_bag_entries(bag_instance_id: String) -> Array[GridItemEntry]:
	if not bag_contents.has(bag_instance_id):
		var no_entries: Array[GridItemEntry] = []
		return no_entries
	return bag_contents[bag_instance_id].entries


## Alle Einträge: aktives Raster, Lager, dann die Taschen in der Reihenfolge ihrer Instanz-IDs im
## Dokument.
func get_all_entries() -> Array[GridItemEntry]:
	var all_entries: Array[GridItemEntry] = []
	all_entries.append_array(active_grid)
	all_entries.append_array(storage_grid)
	for bag_id in bag_contents:
		all_entries.append_array(bag_contents[bag_id].entries)
	return all_entries


## Die Einträge des Containers mit diesem Namen (`ContainerIds`: "active", "storage" oder die
## Instanz-ID einer Tasche). Ein unbekannter Container hat keine Einträge.
func get_container_entries(container_id: String) -> Array[GridItemEntry]:
	if container_id == ContainerIds.ACTIVE:
		return active_grid
	if container_id == ContainerIds.STORAGE:
		return storage_grid
	return get_bag_entries(container_id)


## Derselbe Bestand mit diesen Einträgen im Container mit diesem Namen.
func with_container_entries(
	container_id: String, new_entries: Array[GridItemEntry]
) -> ItemHoldings:
	if container_id == ContainerIds.ACTIVE:
		return with_active_grid(new_entries)
	if container_id == ContainerIds.STORAGE:
		return with_storage_grid(new_entries)
	return with_bag_entries(container_id, new_entries)


## Größe und Filter des Containers mit diesem Namen, oder null, wenn es ihn nicht gibt. Eine Tasche
## ist ein Container, egal wo sie liegt (im Lager oder in einer anderen Tasche, die sie annimmt).
func get_container_def(container_id: String, game_content: GameContent) -> ContainerDef:
	if container_id == ContainerIds.ACTIVE:
		return _get_grid_def(GridLayouts.GridName.ACTIVE, game_content)
	if container_id == ContainerIds.STORAGE:
		return _get_grid_def(GridLayouts.GridName.STORAGE, game_content)
	if ContainerIds.is_compartment(container_id):
		return _get_compartment_def(container_id, game_content)
	var bag_entry := find_entry(container_id)
	if bag_entry == null:
		return null
	var bag_def := game_content.get_item(bag_entry.item_id) as BagItemDef
	return null if bag_def == null else growth.grow_bag(container_id, bag_def.container_def)


## Die Namen der Fächer dieser Station (in der Reihenfolge ihrer Definition); leer, wenn die
## Instanz keine Station im Lager ist.
func get_compartment_container_ids(
	station_instance_id: String, game_content: GameContent
) -> Array[String]:
	var container_ids: Array[String] = []
	var station_def := _find_station_def(station_instance_id, game_content)
	if station_def == null:
		return container_ids
	for compartment in station_def.compartments:
		container_ids.append(ContainerIds.of_compartment(station_instance_id, compartment.id))
	return container_ids


## Der Name des Containers, in dem diese Instanz liegt; leer, wenn sie in keinem liegt.
func find_container_id(instance_id: String) -> String:
	for container_entry in active_grid:
		if container_entry.instance_id == instance_id:
			return ContainerIds.ACTIVE
	for container_entry in storage_grid:
		if container_entry.instance_id == instance_id:
			return ContainerIds.STORAGE
	for bag_id in bag_contents:
		for container_entry in bag_contents[bag_id].entries:
			if container_entry.instance_id == instance_id:
				return bag_id
	return ""


## Der Eintrag mit dieser Instanz-ID aus irgendeinem Container, oder null.
func find_entry(instance_id: String) -> GridItemEntry:
	for container_entry in get_all_entries():
		if container_entry.instance_id == instance_id:
			return container_entry
	return null


func has_instance(instance_id: String) -> bool:
	return find_entry(instance_id) != null


## Wie viele Stück dieser Item-ID es gibt (alle Stapel und Container zusammen).
## Was in einem Fach einer Station liegt, zählt nicht mit: Es steckt im Ofen und steht den anderen
## Berufen nicht zur Verfügung (`with_taken` holt es auch nicht heraus).
func count_of(item_id: String) -> int:
	var total := 0
	for container_entry in _get_available_entries():
		if container_entry.item_id == item_id:
			total += container_entry.count
	return total


## Item-ID -> Stückzahl über Taschen und Lager (ohne Fächer von Stationen). Eingabe für
## `Eligibility` und die Rezept-Fenster.
func get_quantities() -> Dictionary[String, int]:
	var quantities: Dictionary[String, int] = {}
	for container_entry in _get_available_entries():
		quantities[container_entry.item_id] = (
			quantities.get(container_entry.item_id, 0) + container_entry.count
		)
	return quantities


## Dieser Bestand ohne die Instanz (aus welchem Container auch immer). Eine Tasche nimmt ihren
## Inhalt mit, auch die Taschen darin samt deren Inhalt. Gibt es die Instanz nicht, ist es derselbe
## Bestand.
func without_instance(instance_id: String) -> ItemHoldings:
	var updated := ItemHoldings.create(
		_without_instance_in(active_grid, instance_id),
		_without_instance_in(storage_grid, instance_id),
		bag_contents,
		next_stack_number,
		growth
	)
	for removed_id in _collect_subtree_ids(instance_id):
		if updated.bag_contents.has(removed_id):
			updated = updated.with_bag_entries(removed_id, [] as Array[GridItemEntry])
		for bag_id: String in updated.bag_contents.keys():
			if ContainerIds.get_station_id(bag_id) == removed_id:
				updated = updated.with_bag_entries(bag_id, [] as Array[GridItemEntry])
	for bag_id: String in updated.bag_contents.keys():
		var bag_entries := updated.bag_contents[bag_id].entries
		var remaining_entries := _without_instance_in(bag_entries, instance_id)
		if remaining_entries.size() != bag_entries.size():
			updated = updated.with_bag_entries(bag_id, remaining_entries)
	return updated


## Nimmt `quantity` Stück dieses Materials aus den Containern: erst aus den Taschen (in der
## Reihenfolge im Lager), dann aus dem Lager, jeweils aus den kleinsten Stapeln zuerst. Gibt es
## weniger, wird alles genommen; die Entscheidung, ob genug da ist, liegt beim Aufrufer (plan_*).
func with_taken(item_id: String, quantity: int, game_content: GameContent) -> ItemHoldings:
	var updated := self
	var remaining := quantity
	for bag_entry in _find_all_bags(game_content):
		if remaining <= 0:
			break
		var bag_def := game_content.get_item(bag_entry.item_id) as BagItemDef
		var bag_container := ItemContainer.create(
			bag_def.container_def, updated.get_bag_entries(bag_entry.instance_id)
		)
		var bag_take := bag_container.take(item_id, remaining)
		remaining -= bag_take.taken_count
		updated = updated.with_bag_entries(bag_entry.instance_id, bag_take.container.entries)
	if remaining <= 0:
		return updated

	var storage_take := updated._get_storage_container(game_content).take(item_id, remaining)
	return updated.with_storage_grid(storage_take.container.entries)


## Zieht alle Zutaten ab (Rezept, Upgrade-Kosten). Dass genug da ist, hat der Aufrufer vorher
## entschieden (`Eligibility`).
func with_inputs_taken(inputs: Array[RecipeInput], game_content: GameContent) -> ItemHoldings:
	var updated := self
	for recipe_input in inputs:
		updated = updated.with_taken(recipe_input.item_id, recipe_input.quantity, game_content)
	return updated


## Legt ein Stück Ausrüstung (Schmieden, Juwelier, Boss-Beute) an die erste freie Stelle im Lager.
## Erfolg ist ein `HoldingsAddition`. Fehlschlag: `full_code`, wenn das Lager keinen Platz hat
## (siehe `InventoryGrid.add_item_with_full_failure`).
func add_equipment_to_storage(
	item_id: String,
	instance_id: String,
	full_code: String,
	full_message: String,
	game_content: GameContent
) -> Outcome:
	var addition := InventoryGrid.add_item_with_full_failure(
		storage_grid,
		_get_grid_def(GridLayouts.GridName.STORAGE, game_content).size,
		game_content.get_item_shapes_by_item_id(),
		item_id,
		instance_id,
		full_code,
		full_message
	)
	if not addition.is_ok:
		return addition
	return HoldingsAddition.create(with_storage_grid((addition as GridAddition).entries))


## Legt `quantity` Stück Material ab (Beute, Ergebnis des Schmelzens): erst auf vorhandene Stapel
## und freie Felder passender Taschen, dann ins Lager. Was nirgends mehr hineinpasst, bleibt als
## Rest übrig. Ein unbekanntes Item oder eines, das kein Material ist, bleibt ganz übrig.
func with_material_added(
	item_id: String, quantity: int, game_content: GameContent
) -> HoldingsInsertion:
	var item := game_content.get_item(item_id)
	if item == null or not item is StackableItemDef or quantity <= 0:
		return HoldingsInsertion.create(self, maxi(quantity, 0))

	var id_source := InstanceIdSource.create(STACK_ID_PREFIX.trim_suffix("-"), next_stack_number)
	var updated := self
	var remaining := quantity
	for bag_entry in _find_accepting_bags(item, game_content):
		if remaining <= 0:
			break
		var bag_def := game_content.get_item(bag_entry.item_id) as BagItemDef
		var bag_container := ItemContainer.create(
			growth.grow_bag(bag_entry.instance_id, bag_def.container_def),
			updated.get_bag_entries(bag_entry.instance_id)
		)
		var bag_insertion := bag_container.insert_entry(
			GridItemEntry.create(id_source.next_id(), item_id, 0, 0, 0, false, remaining),
			game_content,
			id_source
		)
		remaining = bag_insertion.leftover_count
		updated = updated.with_bag_entries(bag_entry.instance_id, bag_insertion.container.entries)
	if remaining > 0:
		var storage_insertion := updated._get_storage_container(game_content).insert_entry(
			GridItemEntry.create(id_source.next_id(), item_id, 0, 0, 0, false, remaining),
			game_content,
			id_source
		)
		remaining = storage_insertion.leftover_count
		updated = updated.with_storage_grid(storage_insertion.container.entries)
	return HoldingsInsertion.create(
		updated.with_next_stack_number(id_source.next_counter), remaining
	)


## Alle Einträge außer denen in Stationsfächern.
func _get_available_entries() -> Array[GridItemEntry]:
	var available_entries: Array[GridItemEntry] = []
	available_entries.append_array(active_grid)
	available_entries.append_array(storage_grid)
	for bag_id in bag_contents:
		if not ContainerIds.is_compartment(bag_id):
			available_entries.append_array(bag_contents[bag_id].entries)
	return available_entries


func _find_station_def(station_instance_id: String, game_content: GameContent) -> StationItemDef:
	for storage_entry in storage_grid:
		if storage_entry.instance_id == station_instance_id:
			return game_content.get_item(storage_entry.item_id) as StationItemDef
	return null


func _get_compartment_def(container_id: String, game_content: GameContent) -> ContainerDef:
	var station_def := _find_station_def(ContainerIds.get_station_id(container_id), game_content)
	if station_def == null:
		return null
	var compartment := station_def.get_compartment(ContainerIds.get_compartment_name(container_id))
	return null if compartment == null else compartment.container_def


## Alle Taschen: erst die im Lager in der Reihenfolge ihrer Lage (zeilenweise von oben links), dann
## die Taschen in diesen Taschen (je Tasche in der Reihenfolge ihrer Lage).
func _find_all_bags(game_content: GameContent) -> Array[GridItemEntry]:
	var all_bags := _find_bags_in(storage_grid, game_content)
	for storage_bag: GridItemEntry in all_bags.duplicate():
		all_bags.append_array(_find_nested_bags(storage_bag.instance_id, game_content))
	return all_bags


## Die Taschen in der Tasche `bag_instance_id` und in deren Taschen (Teilbaum, nach der Tiefe).
func _find_nested_bags(bag_instance_id: String, game_content: GameContent) -> Array[GridItemEntry]:
	var nested_bags := _find_bags_in(get_bag_entries(bag_instance_id), game_content)
	for nested_bag: GridItemEntry in nested_bags.duplicate():
		nested_bags.append_array(_find_nested_bags(nested_bag.instance_id, game_content))
	return nested_bags


## Die Taschen unter diesen Einträgen in der Reihenfolge ihrer Lage (zeilenweise von oben links).
func _find_bags_in(
	entries: Array[GridItemEntry], game_content: GameContent
) -> Array[GridItemEntry]:
	var bag_entries: Array[GridItemEntry] = []
	for container_entry in entries:
		if game_content.get_item(container_entry.item_id) is BagItemDef:
			bag_entries.append(container_entry)
	bag_entries.sort_custom(
		func(first: GridItemEntry, second: GridItemEntry) -> bool:
			if first.row != second.row:
				return first.row < second.row
			return first.column < second.column
	)
	return bag_entries


## Die Instanz und alles, was in ihr steckt (Taschen in Taschen), als IDs.
func _collect_subtree_ids(instance_id: String) -> Array[String]:
	var subtree_ids: Array[String] = [instance_id]
	for inner_entry in get_bag_entries(instance_id):
		subtree_ids.append_array(_collect_subtree_ids(inner_entry.instance_id))
	return subtree_ids


## Die Taschen, deren Filter dieses Item annimmt: der engste Filter zuerst (ein Erzbeutel vor dem
## Rucksack), bei gleicher Enge in der Reihenfolge im Lager.
func _find_accepting_bags(item: ItemDef, game_content: GameContent) -> Array[GridItemEntry]:
	var accepting_bags: Array[GridItemEntry] = []
	for bag_entry in _find_all_bags(game_content):
		var bag_def := game_content.get_item(bag_entry.item_id) as BagItemDef
		if bag_def.container_def.accepts(item):
			accepting_bags.append(bag_entry)
	accepting_bags.sort_custom(
		func(first: GridItemEntry, second: GridItemEntry) -> bool:
			return _get_filter_width(first, game_content) < _get_filter_width(second, game_content)
	)
	return accepting_bags


## Wie viel die Tasche annimmt: Zahl der erlaubten Items, jede erlaubte Kategorie zählt wie
## `_CATEGORY_WIDTH` Items (eine Kategorie ist immer breiter als einzeln genannte Items: die
## Essenz-Tasche vor dem Erzbeutel, Daniel 23.11.2026); ohne Filter alles.
func _get_filter_width(bag_entry: GridItemEntry, game_content: GameContent) -> int:
	var bag_def := game_content.get_item(bag_entry.item_id) as BagItemDef
	var width := (
		bag_def.container_def.accepted_categories.size() * _CATEGORY_WIDTH
		+ bag_def.container_def.accepted_item_ids.size()
	)
	if width == 0:
		return 1 << 30
	return width


## Größe und Filter eines der beiden Raster samt den zusätzlichen Zeilen.
func _get_grid_def(grid_name: GridLayouts.GridName, game_content: GameContent) -> ContainerDef:
	return game_content.inventory_grid_config.get_container_def(
		grid_name, growth.get_grid_rows(grid_name)
	)


func _get_storage_container(game_content: GameContent) -> ItemContainer:
	return ItemContainer.create(
		_get_grid_def(GridLayouts.GridName.STORAGE, game_content), storage_grid
	)


static func _without_instance_in(
	entries: Array[GridItemEntry], instance_id: String
) -> Array[GridItemEntry]:
	var remaining_entries: Array[GridItemEntry] = []
	for container_entry in entries:
		if container_entry.instance_id != instance_id:
			remaining_entries.append(container_entry)
	return remaining_entries

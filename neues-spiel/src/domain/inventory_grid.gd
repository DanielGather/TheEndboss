class_name InventoryGrid
extends RefCounted
## Reine Raster-Logik für das Ausrüstungs-Inventar (aktives Raster + Lager), inventoryGrid.ts in
## TheIdle. Bewusst ohne Seiteneffekte: Sie entscheidet nur, ob eine Platzierung gültig ist - das
## Schreiben in den Zustand passiert anderswo (Entscheidung von Aktion trennen, Regel 5). Größen und
## Formen kommen als Parameter, nichts wird geladen.
##
## Eine Form ("shape") sind die Zellen-Offsets relativ zur oberen linken Ecke, auf (0, 0)
## normalisiert (`ItemShape.get_cells()`). `shape_by_item_id` ordnet jeder Ausrüstungs-ID ihre
## `ItemShape` zu (`GameContent.get_equipment_shapes_by_item_id()`). Ein Item ohne Eintrag oder mit
## ungültiger Form hat keine Form und wird als GRID_UNKNOWN_ITEM gemeldet.
##
## Die Funktionen auf ganzen Besitzständen oder Layouts (`plan_grid_move`, `repair_grid_layouts`,
## `build_starter_storage_grid`) bekommen stattdessen den `GameContent`: Formen, Filter und
## Rastergrößen stehen dort.
##
## Rahmen als Umrandung (PRD_Rahmen_Umrandung 3.1, Wunsch von Daniel vom 21.11.2026): In einem
## Raster mit `frames_as_outline` (nur das aktive Raster, `ContainerDef`) belegt ein Rahmen keine
## Felder. Es gibt dann zwei Ebenen: Items stören nur Items (mit ihrer Form), Rahmen nur Rahmen (mit
## ihrer Bonusfläche, die ganz im Raster liegen muss; die Rahmenfelder dürfen hinausragen).
##
## Überall sonst (Lager, Taschen, Fächer) belegt ein Rahmen genau seine Bonusfläche, damit er dort
## so aussieht wie im aktiven Raster (Wunsch von Daniel vom 23.11.2026); seine Rahmenfelder belegen
## auch dort nichts und dürfen über den Rand ragen.

## Alle möglichen Drehungen in Vierteldrehungen, in der Reihenfolge, in der `find_first_fit` sie
## ausprobiert.
const ROTATIONS: Array[int] = [0, 1, 2, 3]

## Wohin ein Item aus dem aktiven Raster nach der Reparatur zieht: erst ins aktive Raster, dann ins
## Lager.
const _ACTIVE_THEN_STORAGE: Array[GridLayouts.GridName] = [
	GridLayouts.GridName.ACTIVE, GridLayouts.GridName.STORAGE
]
## Ein Lager-Item bleibt im Lager.
const _STORAGE_ONLY: Array[GridLayouts.GridName] = [GridLayouts.GridName.STORAGE]

const _ERROR_MESSAGES: Dictionary[String, String] = {
	ErrorCodes.GRID_ITEM_NOT_FOUND: "Dieses Item liegt in keinem Inventar.",
	ErrorCodes.GRID_UNKNOWN_CONTAINER: "Diese Tasche gibt es nicht.",
	ErrorCodes.GRID_CONTAINER_REJECTS_ITEM: "Dieses Fach nimmt das Item nicht an.",
	ErrorCodes.GRID_OUT_OF_BOUNDS: "Das Item ragt über den Rand des Rasters hinaus.",
	ErrorCodes.GRID_OVERLAP: "Das Item überlappt ein anderes Item.",
	ErrorCodes.GRID_FRAME_OVERLAP: "Die Fläche überlappt die eines anderen Rahmens.",
	ErrorCodes.GRID_FRAME_PARTIAL:
	"Ein Item liegt ganz in der Fläche eines Rahmens oder ganz daneben.",
	ErrorCodes.GRID_NO_SPACE: "Im Raster ist kein Platz mehr für dieses Item.",
	ErrorCodes.GRID_UNKNOWN_ITEM: "Für dieses Item ist keine Form definiert.",
	ErrorCodes.GRID_DUPLICATE_INSTANCE: "Dieselbe Item-Instanz liegt mehrfach im Raster.",
}


## Dreht eine Form im Uhrzeigersinn und normalisiert sie wieder auf (0, 0).
static func rotate_shape(shape: Array[Vector2i], quarter_turns: int) -> Array[Vector2i]:
	return ShapeUtil.transform_cells(shape, quarter_turns, false)


## Wie viele Zellen die Items dieses Rasters zusammen belegen (für "Belegt X / Y Felder"). Drehen
## und Spiegeln ändern die Zahl nicht, deshalb zählt die Form. Ein Item ohne Form zählt nicht mit
## (`GameContent.validate()` meldet es), ein Rahmen als Umrandung auch nicht; sonst zählt bei einem
## Rahmen seine Bonusfläche.
static func count_occupied_cells(
	entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	frames_as_outline: bool = false
) -> int:
	var cell_count := 0
	for grid_entry in entries:
		var shape: ItemShape = shape_by_item_id.get(grid_entry.item_id, null)
		if shape == null or _is_outline_frame(shape.get_bonus_cells(), frames_as_outline):
			continue
		cell_count += (
			shape.get_cells().size()
			if not shape.has_bonus_cells()
			else shape.get_bonus_cells().size()
		)
	return cell_count


## Zellen, die ein Item im Raster tatsächlich belegt (gespiegelt, gedreht und verschoben).
static func get_occupied_cells(shape: Array[Vector2i], placement: GridPlacement) -> Array[Vector2i]:
	var offset := placement.get_position()
	var occupied_cells: Array[Vector2i] = []
	for cell in ShapeUtil.transform_cells(
		shape, placement.rotation_quarter_turns, placement.is_mirrored
	):
		occupied_cells.append(cell + offset)
	return occupied_cells


## Die Bonusfelder eines Rahmens an dieser Stelle im Raster (gespiegelt, gedreht und verschoben,
## wie die Rahmenfelder). Leer, wenn das Item kein Rahmen ist. Sie belegen nichts: Andere Items
## dürfen
## darauf liegen, nur im Raster müssen sie liegen (`check_placement`).
static func get_bonus_cells(
	shape: Array[Vector2i], bonus_shape: Array[Vector2i], placement: GridPlacement
) -> Array[Vector2i]:
	var offset := placement.get_position()
	var bonus_cells: Array[Vector2i] = []
	for cell in ShapeUtil.transform_bonus_cells(
		shape, bonus_shape, placement.rotation_quarter_turns, placement.is_mirrored
	):
		bonus_cells.append(cell + offset)
	return bonus_cells


## Prüft, ob ein Item mit dieser Form an dieser Stelle ins Raster passt. Fehlschlag mit
## GRID_OUT_OF_BOUNDS, GRID_UNKNOWN_ITEM (ein Item, das schon im Raster liegt, hat keine Form) oder
## GRID_OVERLAP, in dieser Reihenfolge. `ignored_instance_id` blendet beim Verschieben die eigene
## alte Position aus (leer = nichts ausblenden). Bei einem Rahmen (`bonus_shape` nicht leer) zählt
## nur seine Bonusfläche: Sie muss im Raster liegen und darf nichts überlappen. Mit
## `frames_as_outline` stört sie nur die Flächen der anderen Rahmen (GRID_FRAME_OVERLAP), ein Item
## stört nur Items, und ein Item liegt ganz in einer Fläche oder ganz daneben (GRID_FRAME_PARTIAL,
## auch wenn ein Rahmen ein Item nur halb einschlösse).
static func check_placement(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape],
	shape: Array[Vector2i],
	placement: GridPlacement,
	ignored_instance_id: String = "",
	bonus_shape: Array[Vector2i] = [],
	frames_as_outline: bool = false
) -> Outcome:
	var is_outline_frame := _is_outline_frame(bonus_shape, frames_as_outline)
	var footprint := _get_footprint(shape, bonus_shape, placement)
	for new_cell in footprint:
		if not _is_inside_grid(new_cell, grid_size):
			return _failure(ErrorCodes.GRID_OUT_OF_BOUNDS)

	var occupied_cells: Dictionary[Vector2i, bool] = {}
	if not _collect_occupied_cells(
		entries,
		shape_by_item_id,
		ignored_instance_id,
		occupied_cells,
		frames_as_outline,
		is_outline_frame
	):
		return _failure(ErrorCodes.GRID_UNKNOWN_ITEM)
	for new_cell in footprint:
		if occupied_cells.has(new_cell):
			return _failure(
				ErrorCodes.GRID_FRAME_OVERLAP if is_outline_frame else ErrorCodes.GRID_OVERLAP
			)
	if (
		frames_as_outline
		and not _respects_frame_areas(
			entries, shape_by_item_id, ignored_instance_id, footprint, is_outline_frame
		)
	):
		return _failure(ErrorCodes.GRID_FRAME_PARTIAL)
	return Outcome.success()


## Erste freie Stelle (zeilenweise von oben links, Drehungen nacheinander), an die das Item
## passt. Null, wenn nirgends Platz ist, das Item keine Form hat oder ein Item im Raster keine
## Form hat. Ein Rahmen sucht Platz für seine Bonusfläche (die Rahmenfelder dürfen hinausragen);
## mit `frames_as_outline` nur neben den Flächen der anderen Rahmen, ein Item nur neben Items.
static func find_first_fit(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape],
	item_id: String,
	frames_as_outline: bool = false
) -> GridPlacement:
	var shape := _get_cells(shape_by_item_id, item_id)
	if shape.is_empty():
		return null
	var bonus_shape := _get_bonus_cells(shape_by_item_id, item_id)
	var is_outline_frame := _is_outline_frame(bonus_shape, frames_as_outline)
	var occupied_cells: Dictionary[Vector2i, bool] = {}
	if not _collect_occupied_cells(
		entries, shape_by_item_id, "", occupied_cells, frames_as_outline, is_outline_frame
	):
		return null

	# Die belegten Zellen werden einmal gesammelt statt für jede Stelle neu (gleiches Ergebnis wie
	# ein `check_placement` je Stelle, nur ohne die Form jedes Items jedes Mal neu zu lesen).
	for quarter_turns in ROTATIONS:
		var rotated_bonus_cells := ShapeUtil.transform_bonus_cells(
			shape, bonus_shape, quarter_turns, false
		)
		var rotated_footprint := rotated_bonus_cells
		if bonus_shape.is_empty():
			rotated_footprint = rotate_shape(shape, quarter_turns)
		# Die Fläche eines Rahmens beginnt nicht bei (0, 0) der Form: so weit darf er links und oben
		# hinausragen.
		var shift := _get_min_cell(rotated_footprint)
		for row in range(-shift.y, grid_size.y - shift.y):
			for column in range(-shift.x, grid_size.x - shift.x):
				var top_left := Vector2i(column, row)
				if not _fits(rotated_footprint, top_left, grid_size, occupied_cells):
					continue
				if (
					frames_as_outline
					and not _respects_frame_areas(
						entries,
						shape_by_item_id,
						"",
						_shifted(rotated_footprint, top_left),
						is_outline_frame
					)
				):
					continue
				return GridPlacement.create(column, row, quarter_turns)
	return null


## Prüft ein komplettes Raster-Layout: bekannte Items, eindeutige Instanzen, alles im Raster,
## keine Überlappung.
static func validate_grid_layout(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape]
) -> Outcome:
	var seen_instance_ids: Dictionary[String, bool] = {}
	var occupied_cells: Dictionary[Vector2i, bool] = {}

	for grid_entry in entries:
		if seen_instance_ids.has(grid_entry.instance_id):
			return _failure(ErrorCodes.GRID_DUPLICATE_INSTANCE)
		seen_instance_ids[grid_entry.instance_id] = true

		var shape := _get_cells(shape_by_item_id, grid_entry.item_id)
		if shape.is_empty():
			return _failure(ErrorCodes.GRID_UNKNOWN_ITEM)

		for cell in _get_footprint(
			shape,
			_get_bonus_cells(shape_by_item_id, grid_entry.item_id),
			grid_entry.get_placement()
		):
			if not _is_inside_grid(cell, grid_size):
				return _failure(ErrorCodes.GRID_OUT_OF_BOUNDS)
			if occupied_cells.has(cell):
				return _failure(ErrorCodes.GRID_OVERLAP)
			occupied_cells[cell] = true
	return Outcome.success()


## Legt ein neues Item an die erste freie Stelle. Erfolg ist ein `GridAddition` mit dem neuen
## Raster; das ursprüngliche Raster bleibt unverändert. Fehlschlag: GRID_UNKNOWN_ITEM (das Item hat
## keine Form) oder GRID_NO_SPACE (nirgends Platz). TheIdle gibt in beiden Fällen null zurück.
static func add_item_to_grid(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape],
	item_id: String,
	instance_id: String,
	frames_as_outline: bool = false
) -> Outcome:
	if _get_cells(shape_by_item_id, item_id).is_empty():
		return _failure(ErrorCodes.GRID_UNKNOWN_ITEM)

	var placement := find_first_fit(
		entries, grid_size, shape_by_item_id, item_id, frames_as_outline
	)
	if placement == null:
		return _failure(ErrorCodes.GRID_NO_SPACE)

	var new_entries: Array[GridItemEntry] = entries.duplicate()
	new_entries.append(
		GridItemEntry.create(
			instance_id,
			item_id,
			placement.column,
			placement.row,
			placement.rotation_quarter_turns,
			placement.is_mirrored
		)
	)
	return GridAddition.create(new_entries)


## Wie `add_item_to_grid`, für Aufrufer mit einem eigenen Code für "kein Platz" (Schmieden:
## SMITHING_STORAGE_FULL, Boss-Beute: BOSS_LOOT_NO_STORAGE_SPACE). GRID_NO_SPACE wird in diesen Code
## übersetzt. GRID_UNKNOWN_ITEM kann nach `GameContent.validate()` nicht auftreten (jede Ausrüstung
## hat eine gültige Form, Rezepte und Beute verweisen nur auf Ausrüstung): Es ist ein Daten- oder
## Programmierfehler und wird deshalb mit Kontext geloggt und als Fehlschlag gemeldet, nicht
## verschluckt. Die Ausnahme von "die Domain loggt nicht" gilt nur für diesen Fall.
static func add_item_with_full_failure(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape],
	item_id: String,
	instance_id: String,
	full_code: String,
	full_message: String
) -> Outcome:
	var addition := add_item_to_grid(entries, grid_size, shape_by_item_id, item_id, instance_id)
	if addition.is_ok:
		return addition
	if addition.code == ErrorCodes.GRID_NO_SPACE:
		return Outcome.failure(full_code, full_message)

	push_error(
		'%s: Item "%s" (Instanz "%s") hat keine Form.' % [addition.code, item_id, instance_id]
	)
	return addition


## Die Beispiel-Items aus `InventoryGridConfig.starter_storage_item_ids` und die Starter-Taschen
## (`starter_bag_item_ids`) als fertig platziertes Lager-Raster. Instanz-IDs sind deterministisch
## (`starter-<Index>-<Item-ID>`, Taschen `starter-bag-<Index>-<Item-ID>`), damit zwei Aufrufe
## dasselbe Raster liefern. Ein Starter-Item ohne Platz fehlt, der Index zählt trotzdem weiter.
static func build_starter_storage_grid(game_content: GameContent) -> Array[GridItemEntry]:
	var grid_config := game_content.inventory_grid_config
	var storage_grid: Array[GridItemEntry] = []
	for starter_index in grid_config.starter_storage_item_ids.size():
		var starter_item_id := grid_config.starter_storage_item_ids[starter_index]
		storage_grid = _add_starter_item(
			storage_grid,
			starter_item_id,
			"starter-%d-%s" % [starter_index, starter_item_id],
			game_content
		)
	return add_starter_stations(add_starter_bags(storage_grid, game_content), game_content)


## Das Lager mit den Starter-Taschen aus `InventoryGridConfig.starter_bag_item_ids` dazu (an der
## ersten freien Stelle). Eine Tasche ohne Platz fehlt. Auch die Umstellung alter Spielstände legt
## so ihre Taschen an.
static func add_starter_bags(
	storage_entries: Array[GridItemEntry], game_content: GameContent
) -> Array[GridItemEntry]:
	var grid_config := game_content.inventory_grid_config
	var storage_grid := storage_entries
	for bag_index in grid_config.starter_bag_item_ids.size():
		var bag_item_id := grid_config.starter_bag_item_ids[bag_index]
		storage_grid = _add_starter_item(
			storage_grid, bag_item_id, "starter-bag-%d-%s" % [bag_index, bag_item_id], game_content
		)
	return storage_grid


## Das Lager mit den Starter-Taschen, deren Item-ID dort noch nicht liegt (an der ersten freien
## Stelle, Instanz-ID wie bei `add_starter_bags`). So bekommt ein älterer Spielstand eine neue
## Starter-Tasche (die Essenz-Tasche, PRD Essenzen 3), ohne dass vorhandene doppelt kommen.
static func add_missing_starter_bags(
	storage_entries: Array[GridItemEntry], game_content: GameContent
) -> Array[GridItemEntry]:
	var grid_config := game_content.inventory_grid_config
	var storage_grid := storage_entries
	for bag_index in grid_config.starter_bag_item_ids.size():
		var bag_item_id := grid_config.starter_bag_item_ids[bag_index]
		if storage_grid.any(
			func(entry: GridItemEntry) -> bool: return entry.item_id == bag_item_id
		):
			continue
		storage_grid = _add_starter_item(
			storage_grid, bag_item_id, "starter-bag-%d-%s" % [bag_index, bag_item_id], game_content
		)
	return storage_grid


## Das Lager mit den Starter-Stationen aus `InventoryGridConfig.starter_station_item_ids` dazu (an
## der ersten freien Stelle). Die Instanz-ID ist deterministisch
## (`starter-station-<Index>-<Item-ID>`): Liegt eine Station mit dieser ID schon im Lager, bleibt
## sie, so ergänzt der Aufruf nur, was fehlt. Eine Station ohne Platz fehlt.
static func add_starter_stations(
	storage_entries: Array[GridItemEntry], game_content: GameContent
) -> Array[GridItemEntry]:
	var grid_config := game_content.inventory_grid_config
	var storage_grid := storage_entries
	for station_index in grid_config.starter_station_item_ids.size():
		var station_item_id := grid_config.starter_station_item_ids[station_index]
		var station_instance_id := "starter-station-%d-%s" % [station_index, station_item_id]
		if _has_instance(storage_grid, station_instance_id):
			continue
		storage_grid = _add_starter_item(
			storage_grid, station_item_id, station_instance_id, game_content
		)
	return storage_grid


## Entscheidung für ein Verschieben (innerhalb eines Containers oder von Container zu Container: die
## zwei Raster und die Innenraster der Taschen): gültig oder nicht, plus der Besitz danach. Ändert
## nichts am Eingang. Erfolg ist ein `GridMovePlan`. Fehlschlag: GRID_ITEM_NOT_FOUND (die Instanz
## liegt in keinem Container), GRID_UNKNOWN_CONTAINER (die Tasche gibt es nicht),
## GRID_UNKNOWN_ITEM (das Item hat keine Form), GRID_CONTAINER_REJECTS_ITEM (der Filter des Ziels
## nimmt das Item nicht an; GRID_RELIC_ONLY_MINTED bei einem Relikt im aktiven Raster) oder der
## Fehler von `check_placement` im Ziel. Ein Stapel behält beim
## Verschieben seine Stückzahl.
static func plan_grid_move(
	holdings: ItemHoldings, move: GridMove, game_content: GameContent
) -> Outcome:
	var moved_entry := holdings.find_entry(move.instance_id)
	if moved_entry == null:
		return _failure(ErrorCodes.GRID_ITEM_NOT_FOUND)

	var target_container_id := move.get_target_container_id()
	var target_def := holdings.get_container_def(target_container_id, game_content)
	if target_def == null:
		return _failure(ErrorCodes.GRID_UNKNOWN_CONTAINER)

	var shape_by_item_id := game_content.get_item_shapes_by_item_id()
	var shape := _get_cells(shape_by_item_id, moved_entry.item_id)
	if shape.is_empty():
		return _failure(ErrorCodes.GRID_UNKNOWN_ITEM)
	var moved_item := game_content.get_item(moved_entry.item_id)
	if not target_def.accepts(moved_item):
		if moved_item is RelicItemDef and target_container_id == ContainerIds.ACTIVE:
			return relic_only_minted(game_content)
		return _failure(ErrorCodes.GRID_CONTAINER_REJECTS_ITEM)
	var staff_check := StaffRules.check_enters_container(
		holdings, moved_entry, target_container_id, game_content
	)
	if not staff_check.is_ok:
		return staff_check

	var placement_check := check_placement(
		holdings.get_container_entries(target_container_id),
		target_def.size,
		shape_by_item_id,
		shape,
		move.placement,
		move.instance_id,
		_get_bonus_cells(shape_by_item_id, moved_entry.item_id),
		target_def.frames_as_outline
	)
	if not placement_check.is_ok:
		return placement_check

	var source_container_id := holdings.find_container_id(move.instance_id)
	var holdings_after_move := holdings.with_container_entries(
		source_container_id,
		_without_instance(holdings.get_container_entries(source_container_id), move.instance_id)
	)
	var target_entries: Array[GridItemEntry] = (
		holdings_after_move.get_container_entries(target_container_id).duplicate()
	)
	target_entries.append(moved_entry.with_placement(move.placement))
	return GridMovePlan.create(
		holdings_after_move.with_container_entries(target_container_id, target_entries)
	)


## Räumt gespeicherte Raster nach einer Änderung der Item-Formen in der Config auf: Items, die jetzt
## über den Rand ragen oder ein anderes überlappen, rücken an die erste freie Stelle desselben
## Rasters, sonst ins Lager. Es geht nie ein Item verloren (passt es nirgends, bleibt es
## unverändert). Deterministisch. Gibt dieselben Layouts zurück (dasselbe Objekt), wenn nichts zu
## tun war. `growth` ist das Wachstum des Spielers (`null` = keine).
static func repair_grid_layouts(
	layouts: GridLayouts, game_content: GameContent, growth: ContainerGrowth = null
) -> GridLayouts:
	var grid_config := game_content.inventory_grid_config
	if growth == null:
		growth = ContainerGrowth.create_empty()
	var active_def := grid_config.get_container_def(
		GridLayouts.GridName.ACTIVE, growth.get_grid_gain(GridLayouts.GridName.ACTIVE)
	)
	var storage_def := grid_config.get_container_def(
		GridLayouts.GridName.STORAGE, growth.storage_gain
	)
	var def_by_grid: Dictionary[GridLayouts.GridName, ContainerDef] = {
		GridLayouts.GridName.ACTIVE: active_def, GridLayouts.GridName.STORAGE: storage_def
	}
	var shape_by_item_id := game_content.get_item_shapes_by_item_id()
	var active_split := _split_by_fit(
		layouts.active_grid, active_def.size, shape_by_item_id, active_def.frames_as_outline
	)
	var storage_split := _split_by_fit(layouts.storage_grid, storage_def.size, shape_by_item_id)
	if active_split.displaced.is_empty() and storage_split.displaced.is_empty():
		return layouts

	var repaired := GridLayouts.create(active_split.kept, storage_split.kept)
	var still_homeless: Array[GridItemEntry] = []
	repaired = _relocate_all(
		active_split.displaced,
		_ACTIVE_THEN_STORAGE,
		repaired,
		still_homeless,
		shape_by_item_id,
		def_by_grid
	)
	repaired = _relocate_all(
		storage_split.displaced,
		_STORAGE_ONLY,
		repaired,
		still_homeless,
		shape_by_item_id,
		def_by_grid
	)
	repaired.storage_grid.append_array(still_homeless)
	return repaired


static func _has_instance(entries: Array[GridItemEntry], instance_id: String) -> bool:
	for container_entry in entries:
		if container_entry.instance_id == instance_id:
			return true
	return false


static func _add_starter_item(
	storage_entries: Array[GridItemEntry],
	item_id: String,
	instance_id: String,
	game_content: GameContent
) -> Array[GridItemEntry]:
	var addition := add_item_to_grid(
		storage_entries,
		game_content.inventory_grid_config.storage_grid_size,
		game_content.get_item_shapes_by_item_id(),
		item_id,
		instance_id
	)
	if not addition.is_ok:
		return storage_entries
	return (addition as GridAddition).entries


## Ein Relikt darf nicht ins aktive Raster: mit dem Hinweis aufs Prägen beim Juwelier.
static func relic_only_minted(game_content: GameContent) -> Outcome:
	return Outcome.failure(
		ErrorCodes.GRID_RELIC_ONLY_MINTED, game_content.relics.visual.active_grid_rejected_text
	)


static func _failure(error_code: String) -> Outcome:
	return Outcome.failure(error_code, _ERROR_MESSAGES[error_code])


static func _is_inside_grid(cell: Vector2i, grid_size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < grid_size.x and cell.y < grid_size.y


## Die Zellen der Form dieses Items, leer wenn es keine (gültige) Form hat.
static func _get_cells(
	shape_by_item_id: Dictionary[String, ItemShape], item_id: String
) -> Array[Vector2i]:
	var item_shape: ItemShape = shape_by_item_id.get(item_id, null)
	if item_shape == null:
		var no_cells: Array[Vector2i] = []
		return no_cells
	return item_shape.get_cells()


## Die Bonusfelder der Form dieses Items (nur Rahmen haben welche), sonst leer.
static func _get_bonus_cells(
	shape_by_item_id: Dictionary[String, ItemShape], item_id: String
) -> Array[Vector2i]:
	var item_shape: ItemShape = shape_by_item_id.get(item_id, null)
	if item_shape == null:
		var no_cells: Array[Vector2i] = []
		return no_cells
	return item_shape.get_bonus_cells()


## Trägt die Zellen aller Einträge (ohne `ignored_instance_id`) in `occupied_cells` ein. Gibt false
## zurück, sobald ein Eintrag keine Form hat; `occupied_cells` ist dann unvollständig. Mit
## `frames_as_outline` nur die Einträge einer Ebene: die Bonusflächen der Rahmen
## (`frame_layer`) oder die Formen der übrigen Items.
static func _collect_occupied_cells(
	entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	ignored_instance_id: String,
	occupied_cells: Dictionary[Vector2i, bool],
	frames_as_outline: bool = false,
	frame_layer: bool = false
) -> bool:
	for grid_entry in entries:
		if not ignored_instance_id.is_empty() and grid_entry.instance_id == ignored_instance_id:
			continue
		var shape := _get_cells(shape_by_item_id, grid_entry.item_id)
		if shape.is_empty():
			return false
		var bonus_shape := _get_bonus_cells(shape_by_item_id, grid_entry.item_id)
		if _is_outline_frame(bonus_shape, frames_as_outline) != frame_layer:
			continue
		for cell in _get_footprint(shape, bonus_shape, grid_entry.get_placement()):
			occupied_cells[cell] = true
	return true


## Liegt dieses Item (mit diesen Bonusfeldern) als Umrandung? Nur ein Rahmen, nur mit
## `frames_as_outline`.
static func _is_outline_frame(bonus_shape: Array[Vector2i], frames_as_outline: bool) -> bool:
	return frames_as_outline and not bonus_shape.is_empty()


## Die Zellen, mit denen ein Item an dieser Stelle andere stört: seine Form, ein Rahmen nur seine
## Bonusfläche (überall, Daniel 23.11.2026).
static func _get_footprint(
	shape: Array[Vector2i], bonus_shape: Array[Vector2i], placement: GridPlacement
) -> Array[Vector2i]:
	if not bonus_shape.is_empty():
		return get_bonus_cells(shape, bonus_shape, placement)
	return get_occupied_cells(shape, placement)


## Liegt jedes Item ganz in einer Rahmen-Fläche oder ganz daneben, wenn `footprint` (Felder eines
## Items oder die Fläche eines Rahmens, `is_frame`) dazukommt? Nur im Raster mit Umrandung.
static func _respects_frame_areas(
	entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	ignored_instance_id: String,
	footprint: Array[Vector2i],
	is_frame: bool
) -> bool:
	for grid_entry in entries:
		if not ignored_instance_id.is_empty() and grid_entry.instance_id == ignored_instance_id:
			continue
		var bonus_shape := _get_bonus_cells(shape_by_item_id, grid_entry.item_id)
		if bonus_shape.is_empty() != is_frame:
			continue
		var other_cells := _get_footprint(
			_get_cells(shape_by_item_id, grid_entry.item_id),
			bonus_shape,
			grid_entry.get_placement()
		)
		var item_cells := other_cells if is_frame else footprint
		var area_cells := footprint if is_frame else other_cells
		var inside_count := 0
		for cell in item_cells:
			if area_cells.has(cell):
				inside_count += 1
		if inside_count > 0 and inside_count < item_cells.size():
			return false
	return true


## Die Zellen, um `offset` verschoben.
static func _shifted(cells: Array[Vector2i], offset: Vector2i) -> Array[Vector2i]:
	var shifted_cells: Array[Vector2i] = []
	for cell in cells:
		shifted_cells.append(cell + offset)
	return shifted_cells


## Die kleinste Spalte und Zeile dieser Zellen (0, 0 ohne Zellen).
static func _get_min_cell(cells: Array[Vector2i]) -> Vector2i:
	if cells.is_empty():
		return Vector2i.ZERO
	var min_cell := cells[0]
	for cell in cells:
		min_cell = Vector2i(mini(min_cell.x, cell.x), mini(min_cell.y, cell.y))
	return min_cell


## Passt die schon gedrehte Form mit ihrer oberen linken Ecke auf `top_left` ins Raster?
static func _fits(
	rotated_shape: Array[Vector2i],
	top_left: Vector2i,
	grid_size: Vector2i,
	occupied_cells: Dictionary[Vector2i, bool]
) -> bool:
	for cell in rotated_shape:
		var grid_cell := cell + top_left
		if not _is_inside_grid(grid_cell, grid_size) or occupied_cells.has(grid_cell):
			return false
	return true


static func _without_instance(
	entries: Array[GridItemEntry], instance_id: String
) -> Array[GridItemEntry]:
	var remaining_entries: Array[GridItemEntry] = []
	for grid_entry in entries:
		if grid_entry.instance_id != instance_id:
			remaining_entries.append(grid_entry)
	return remaining_entries


## Teilt ein Raster der Reihe nach in Einträge, die (neben den schon behaltenen) noch passen, und
## in verdrängte.
static func _split_by_fit(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape],
	frames_as_outline: bool = false
) -> _FitSplit:
	var split := _FitSplit.new()
	for grid_entry in entries:
		var shape := _get_cells(shape_by_item_id, grid_entry.item_id)
		# Ohne Form (Config-Fehler) bleibt das Item unverändert, statt zu verschwinden.
		var fits := (
			shape.is_empty()
			or (
				check_placement(
					split.kept,
					grid_size,
					shape_by_item_id,
					shape,
					grid_entry.get_placement(),
					"",
					_get_bonus_cells(shape_by_item_id, grid_entry.item_id),
					frames_as_outline
				)
				. is_ok
			)
		)
		if fits:
			split.kept.append(grid_entry)
		else:
			split.displaced.append(grid_entry)
	return split


## Legt alle verdrängten Einträge der Reihe nach um. Wer nirgends Platz findet, kommt in
## `still_homeless`.
static func _relocate_all(
	displaced_entries: Array[GridItemEntry],
	grid_order: Array[GridLayouts.GridName],
	layouts: GridLayouts,
	still_homeless: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	def_by_grid: Dictionary[GridLayouts.GridName, ContainerDef]
) -> GridLayouts:
	var relocated_layouts := layouts
	for displaced_entry in displaced_entries:
		var next_layouts := _relocate(
			displaced_entry, grid_order, relocated_layouts, shape_by_item_id, def_by_grid
		)
		if next_layouts == null:
			still_homeless.append(displaced_entry)
		else:
			relocated_layouts = next_layouts
	return relocated_layouts


## Neue Layouts mit dem Eintrag an der ersten freien Stelle des ersten Rasters aus `grid_order`, in
## dem er Platz hat (mit derselben Instanz- und Item-ID). Null, wenn nirgends.
static func _relocate(
	displaced_entry: GridItemEntry,
	grid_order: Array[GridLayouts.GridName],
	layouts: GridLayouts,
	shape_by_item_id: Dictionary[String, ItemShape],
	def_by_grid: Dictionary[GridLayouts.GridName, ContainerDef]
) -> GridLayouts:
	for grid_name in grid_order:
		var addition := add_item_to_grid(
			layouts.get_grid(grid_name),
			def_by_grid[grid_name].size,
			shape_by_item_id,
			displaced_entry.item_id,
			displaced_entry.instance_id,
			def_by_grid[grid_name].frames_as_outline
		)
		if addition.is_ok:
			return layouts.with_grid(
				grid_name, _with_kept_count((addition as GridAddition).entries, displaced_entry)
			)
	return null


## Ein Stapel behält beim Umlegen seine Stückzahl (`add_item_to_grid` legt ein Stück an).
static func _with_kept_count(
	placed_entries: Array[GridItemEntry], displaced_entry: GridItemEntry
) -> Array[GridItemEntry]:
	var counted_entries: Array[GridItemEntry] = []
	for placed_entry in placed_entries:
		if placed_entry.instance_id == displaced_entry.instance_id:
			placed_entry = placed_entry.with_count(displaced_entry.count)
		counted_entries.append(placed_entry)
	return counted_entries


## Räumt Taschen und Fächer auf wie `repair_grid_layouts` die Raster: Was dort über den Rand ragt
## oder ein anderes Item überlappt (z. B. ein Item in der Mitte eines Rahmens, seit Rahmen überall
## ihre Fläche belegen, Daniel 23.11.2026), kommt ins Lager; passt es dort nicht, bleibt es, wo es
## war. Dasselbe Objekt, wenn nichts zu tun war.
static func repair_containers(holdings: ItemHoldings, game_content: GameContent) -> ItemHoldings:
	var shape_by_item_id := game_content.get_item_shapes_by_item_id()
	var storage_size := holdings.get_container_def(ContainerIds.STORAGE, game_content).size
	var repaired := holdings
	for container_id in holdings.bag_contents:
		var container_def := holdings.get_container_def(container_id, game_content)
		if container_def == null:
			continue
		var split := _split_by_fit(
			holdings.get_bag_entries(container_id),
			container_def.size,
			shape_by_item_id,
			container_def.frames_as_outline
		)
		if split.displaced.is_empty():
			continue
		var storage := repaired.storage_grid
		for displaced_entry in split.displaced:
			var addition := add_item_to_grid(
				storage,
				storage_size,
				shape_by_item_id,
				displaced_entry.item_id,
				displaced_entry.instance_id
			)
			if not addition.is_ok:
				split.kept.append(displaced_entry)
				continue
			storage = _with_kept_count((addition as GridAddition).entries, displaced_entry)
		repaired = repaired.with_bag_entries(container_id, split.kept).with_storage_grid(storage)
	return repaired


## Ergebnis von `_split_by_fit`: die Einträge, die bleiben, und die verdrängten.
class _FitSplit:
	extends RefCounted

	var kept: Array[GridItemEntry] = []
	var displaced: Array[GridItemEntry] = []

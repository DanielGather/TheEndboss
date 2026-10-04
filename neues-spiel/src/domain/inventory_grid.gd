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

## Alle möglichen Drehungen in Vierteldrehungen, in der Reihenfolge, in der `find_first_fit` sie
## ausprobiert.
const ROTATIONS: Array[int] = [0, 1, 2, 3]

const _ERROR_MESSAGES: Dictionary[String, String] = {
	ErrorCodes.GRID_ITEM_NOT_FOUND: "Dieses Item liegt in keinem der beiden Raster.",
	ErrorCodes.GRID_OUT_OF_BOUNDS: "Das Item ragt über den Rand des Rasters hinaus.",
	ErrorCodes.GRID_OVERLAP: "Das Item überlappt ein anderes Item.",
	ErrorCodes.GRID_NO_SPACE: "Im Raster ist kein Platz mehr für dieses Item.",
	ErrorCodes.GRID_UNKNOWN_ITEM: "Für dieses Item ist keine Form definiert.",
	ErrorCodes.GRID_DUPLICATE_INSTANCE: "Dieselbe Item-Instanz liegt mehrfach im Raster.",
}


## Dreht eine Form im Uhrzeigersinn und normalisiert sie wieder auf (0, 0).
static func rotate_shape(shape: Array[Vector2i], quarter_turns: int) -> Array[Vector2i]:
	var rotated_cells: Array[Vector2i] = shape.duplicate()
	if rotated_cells.is_empty():
		return rotated_cells

	for _turn in quarter_turns:
		var turned_cells: Array[Vector2i] = []
		for cell in rotated_cells:
			turned_cells.append(Vector2i(-cell.y, cell.x))
		rotated_cells = ItemShape.normalize_cells(turned_cells)
	return rotated_cells


## Zellen, die ein Item im Raster tatsächlich belegt (gedreht und verschoben).
static func get_occupied_cells(shape: Array[Vector2i], placement: GridPlacement) -> Array[Vector2i]:
	var offset := placement.get_position()
	var occupied_cells: Array[Vector2i] = []
	for cell in rotate_shape(shape, placement.rotation_quarter_turns):
		occupied_cells.append(cell + offset)
	return occupied_cells


## Prüft, ob ein Item mit dieser Form an dieser Stelle ins Raster passt. Fehlschlag mit
## GRID_OUT_OF_BOUNDS, GRID_UNKNOWN_ITEM (ein Item, das schon im Raster liegt, hat keine Form) oder
## GRID_OVERLAP, in dieser Reihenfolge. `ignored_instance_id` blendet beim Verschieben die eigene
## alte Position aus (leer = nichts ausblenden).
static func check_placement(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape],
	shape: Array[Vector2i],
	placement: GridPlacement,
	ignored_instance_id: String = ""
) -> Outcome:
	var new_cells := get_occupied_cells(shape, placement)
	for new_cell in new_cells:
		if not _is_inside_grid(new_cell, grid_size):
			return _failure(ErrorCodes.GRID_OUT_OF_BOUNDS)

	var occupied_cells: Dictionary[Vector2i, bool] = {}
	if not _collect_occupied_cells(entries, shape_by_item_id, ignored_instance_id, occupied_cells):
		return _failure(ErrorCodes.GRID_UNKNOWN_ITEM)
	for new_cell in new_cells:
		if occupied_cells.has(new_cell):
			return _failure(ErrorCodes.GRID_OVERLAP)
	return Outcome.success()


## Erste freie Stelle (zeilenweise von oben links, Drehungen nacheinander), an die das Item
## passt. Null, wenn nirgends Platz ist, das Item keine Form hat oder ein Item im Raster keine
## Form hat.
static func find_first_fit(
	entries: Array[GridItemEntry],
	grid_size: Vector2i,
	shape_by_item_id: Dictionary[String, ItemShape],
	item_id: String
) -> GridPlacement:
	var shape := _get_cells(shape_by_item_id, item_id)
	if shape.is_empty():
		return null
	var occupied_cells: Dictionary[Vector2i, bool] = {}
	if not _collect_occupied_cells(entries, shape_by_item_id, "", occupied_cells):
		return null

	# Die belegten Zellen werden einmal gesammelt statt für jede Stelle neu (gleiches Ergebnis wie
	# ein `check_placement` je Stelle, nur ohne die Form jedes Items jedes Mal neu zu lesen).
	for quarter_turns in ROTATIONS:
		var rotated_shape := rotate_shape(shape, quarter_turns)
		for row in grid_size.y:
			for column in grid_size.x:
				if _fits(rotated_shape, Vector2i(column, row), grid_size, occupied_cells):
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

		for cell in get_occupied_cells(shape, grid_entry.get_placement()):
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
	instance_id: String
) -> Outcome:
	if _get_cells(shape_by_item_id, item_id).is_empty():
		return _failure(ErrorCodes.GRID_UNKNOWN_ITEM)

	var placement := find_first_fit(entries, grid_size, shape_by_item_id, item_id)
	if placement == null:
		return _failure(ErrorCodes.GRID_NO_SPACE)

	var new_entries: Array[GridItemEntry] = entries.duplicate()
	new_entries.append(
		GridItemEntry.create(
			instance_id, item_id, placement.column, placement.row, placement.rotation_quarter_turns
		)
	)
	return GridAddition.create(new_entries)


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


## Trägt die Zellen aller Einträge (ohne `ignored_instance_id`) in `occupied_cells` ein. Gibt false
## zurück, sobald ein Eintrag keine Form hat; `occupied_cells` ist dann unvollständig.
static func _collect_occupied_cells(
	entries: Array[GridItemEntry],
	shape_by_item_id: Dictionary[String, ItemShape],
	ignored_instance_id: String,
	occupied_cells: Dictionary[Vector2i, bool]
) -> bool:
	for grid_entry in entries:
		if not ignored_instance_id.is_empty() and grid_entry.instance_id == ignored_instance_id:
			continue
		var shape := _get_cells(shape_by_item_id, grid_entry.item_id)
		if shape.is_empty():
			return false
		for cell in get_occupied_cells(shape, grid_entry.get_placement()):
			occupied_cells[cell] = true
	return true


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

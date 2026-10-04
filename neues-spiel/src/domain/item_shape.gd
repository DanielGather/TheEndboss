class_name ItemShape
extends Resource
## Form einer Ausrüstung im Raster (ItemShapeRows und parseShapeRows in TheIdle).
##
## In der Config als Zeilen: "X" = belegte Zelle, "." = leer. Jede Zeile gleich lang (mit "."
## auffüllen), die belegten Zellen müssen zusammenhängen. Gedreht wird im Spiel (Action
## `rotate_item`), dafür ist hier nichts einzutragen. Beispiele:
##   ["XX", "XX"]       = 2 oben + 2 unten (4 Zellen)
##   ["XXX"]            = 3 Zellen in einer Reihe
##   ["XXX", "X.X"]     = 3 oben, links und rechts je 1 darunter
##   ["X.", "X.", "XX"] = L aus 4 Zellen
## Ein Tippfehler meldet `validate()` (und damit `GameContent.validate()`) mit dem Grund.
##
## Zellen sind `Vector2i` (x = Spalte, y = Zeile), relativ zur oberen linken Ecke und immer auf
## (0, 0) normalisiert.

const OCCUPIED_SYMBOL: String = "X"
const EMPTY_SYMBOL: String = "."

@export_group("Form")
## Die Zeilen der Form von oben nach unten, z. B. ["XX", "X."]. "X" = belegt, "." = leer.
@export var rows: PackedStringArray = PackedStringArray()


static func from_rows(shape_rows: PackedStringArray) -> ItemShape:
	var shape := ItemShape.new()
	shape.rows = shape_rows
	return shape


## Wandelt die Zeilen-Schreibweise in Zellen-Offsets. Leere Liste, wenn die Form ungültig ist
## (Grund: `describe_rows_problem`).
static func parse_rows(shape_rows: PackedStringArray) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not describe_rows_problem(shape_rows).is_empty():
		return cells

	for row_index in shape_rows.size():
		for column_index in shape_rows[row_index].length():
			if shape_rows[row_index][column_index] == OCCUPIED_SYMBOL:
				cells.append(Vector2i(column_index, row_index))
	return normalize_cells(cells)


## Warum eine Zeilen-Form ungültig ist (lesbar für die Config-Validierung), oder ein leerer Text,
## wenn sie gültig ist.
static func describe_rows_problem(shape_rows: PackedStringArray) -> String:
	if shape_rows.is_empty():
		return "keine Zeilen"
	for shape_row in shape_rows:
		if shape_row.length() != shape_rows[0].length():
			return (
				'Zeilen sind unterschiedlich lang (%s) - mit "." auffüllen'
				% ", ".join(
					Array(shape_rows).map(
						func(row_text: String) -> String: return '"%s"' % row_text
					)
				)
			)

	var occupied_cells: Array[Vector2i] = []
	for row_index in shape_rows.size():
		for column_index in shape_rows[row_index].length():
			var symbol := shape_rows[row_index][column_index]
			if symbol != OCCUPIED_SYMBOL and symbol != EMPTY_SYMBOL:
				return 'unbekanntes Zeichen "%s" (erlaubt: X und .)' % symbol
			if symbol == OCCUPIED_SYMBOL:
				occupied_cells.append(Vector2i(column_index, row_index))

	if occupied_cells.is_empty():
		return "keine belegte Zelle (X)"
	if not _is_connected(occupied_cells):
		return "die belegten Zellen hängen nicht zusammen"
	return ""


## Die Zellen dieser Form (leer, wenn die Form ungültig ist).
func get_cells() -> Array[Vector2i]:
	return parse_rows(rows)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var rows_problem := describe_rows_problem(rows)
	if not rows_problem.is_empty():
		problems.append("Form ungültig: %s." % rows_problem)
	return problems


## Schiebt die Zellen so, dass die kleinste Spalte und die kleinste Zeile 0 sind (normalizeShape in
## TheIdle). Auch `InventoryGrid.rotate_shape` normalisiert damit nach jeder Drehung. Die Liste
## darf nicht leer sein.
static func normalize_cells(cells: Array[Vector2i]) -> Array[Vector2i]:
	var min_column := cells[0].x
	var min_row := cells[0].y
	for cell in cells:
		min_column = mini(min_column, cell.x)
		min_row = mini(min_row, cell.y)

	var normalized_cells: Array[Vector2i] = []
	for cell in cells:
		normalized_cells.append(cell - Vector2i(min_column, min_row))
	return normalized_cells


## Zusammenhängend heißt über gemeinsame Kanten (kein Eck-Kontakt).
static func _is_connected(cells: Array[Vector2i]) -> bool:
	var remaining: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		remaining[cell] = true

	var to_visit: Array[Vector2i] = [cells[0]]
	remaining.erase(cells[0])
	while not to_visit.is_empty():
		var current_cell: Vector2i = to_visit.pop_back()
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var neighbour := current_cell + step
			if remaining.erase(neighbour):
				to_visit.append(neighbour)
	return remaining.is_empty()

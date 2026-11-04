class_name ItemShape
extends Resource
## Form einer Ausrüstung im Raster (ItemShapeRows und parseShapeRows in TheIdle).
##
## In der Config als Zeilen: "X" = belegte Zelle, "." = leer. Jede Zeile gleich lang (mit "."
## auffüllen), die belegten Zellen müssen zusammenhängen. Gedreht und gespiegelt wird im Spiel
## (Actions `rotate_item`, `mirror_item`), dafür ist hier nichts einzutragen. Beispiele:
##   ["XX", "XX"]       = 2 oben + 2 unten (4 Zellen)
##   ["XXX"]            = 3 Zellen in einer Reihe
##   ["XXX", "X.X"]     = 3 oben, links und rechts je 1 darunter
##   ["X.", "X.", "XX"] = L aus 4 Zellen
##
## Ein Rahmen (Juwelier) hat zusätzlich "O" = Bonusfeld: ein freies Feld im Inneren, das andere
## Items
## belegen dürfen. Die Rahmenfelder (X) dürfen dann auch nur an den Ecken zusammenhängen, und jedes
## Bonusfeld muss von X oder O umgeben sein (sonst ist der Rahmen offen). Beispiel:
##   [".XXX..", "XOOOX.", "XOOOOX", ".XOOX.", "..XX.."]
## `get_cells()` liefert nur die X, `get_bonus_cells()` die O.
## Ein Tippfehler meldet `validate()` (und damit `GameContent.validate()`) mit dem Grund.
##
## Zellen sind `Vector2i` (x = Spalte, y = Zeile), relativ zur oberen linken Ecke und immer auf
## (0, 0) normalisiert.

const OCCUPIED_SYMBOL: String = "X"
const EMPTY_SYMBOL: String = "."
const BONUS_SYMBOL: String = "O"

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
	return normalize_cells(_find_cells(shape_rows, OCCUPIED_SYMBOL))


## Die Bonusfelder (O) eines Rahmens, mit derselben Verschiebung wie die Rahmenfelder normalisiert
## (nicht für sich): Jedes Bonusfeld bleibt an seinem Platz im Rahmen. Leer ohne O oder bei einer
## ungültigen Form.
static func parse_bonus_rows(shape_rows: PackedStringArray) -> Array[Vector2i]:
	var bonus_cells: Array[Vector2i] = []
	if not describe_rows_problem(shape_rows).is_empty():
		return bonus_cells

	var frame_origin := _find_origin(_find_cells(shape_rows, OCCUPIED_SYMBOL))
	for cell in _find_cells(shape_rows, BONUS_SYMBOL):
		bonus_cells.append(cell - frame_origin)
	return bonus_cells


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

	for shape_row in shape_rows:
		for column_index in shape_row.length():
			var symbol := shape_row[column_index]
			if symbol != OCCUPIED_SYMBOL and symbol != EMPTY_SYMBOL and symbol != BONUS_SYMBOL:
				return 'unbekanntes Zeichen "%s" (erlaubt: X, O und .)' % symbol

	var occupied_cells := _find_cells(shape_rows, OCCUPIED_SYMBOL)
	var bonus_cells := _find_cells(shape_rows, BONUS_SYMBOL)
	if occupied_cells.is_empty():
		return "keine belegte Zelle (X)"
	# Ein Rahmen darf an den Ecken zusammenhängen (der Keilrahmen tut es), eine normale Form nicht.
	if not _is_connected(occupied_cells, not bonus_cells.is_empty()):
		return "die belegten Zellen hängen nicht zusammen"
	return _describe_open_frame_problem(shape_rows, bonus_cells)


## Die Zellen dieser Form (leer, wenn die Form ungültig ist).
func get_cells() -> Array[Vector2i]:
	return parse_rows(rows)


## Die Bonusfelder (O), leer bei einer normalen Form oder einer ungültigen.
func get_bonus_cells() -> Array[Vector2i]:
	return parse_bonus_rows(rows)


## Hat die Form Bonusfelder (ist sie ein Rahmen)?
func has_bonus_cells() -> bool:
	for shape_row in rows:
		if shape_row.contains(BONUS_SYMBOL):
			return true
	return false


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


## Zusammenhängend heißt über gemeinsame Kanten (kein Eck-Kontakt), bei `include_diagonals` auch
## über Ecken.
static func _is_connected(cells: Array[Vector2i], include_diagonals: bool = false) -> bool:
	var remaining: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		remaining[cell] = true

	var steps: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
	if include_diagonals:
		steps.append_array(
			[Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)] as Array[Vector2i]
		)

	var to_visit: Array[Vector2i] = [cells[0]]
	remaining.erase(cells[0])
	while not to_visit.is_empty():
		var current_cell: Vector2i = to_visit.pop_back()
		for step in steps:
			var neighbour := current_cell + step
			if remaining.erase(neighbour):
				to_visit.append(neighbour)
	return remaining.is_empty()


## Alle Zellen mit diesem Zeichen, unverschoben (Spalte, Zeile im Raster).
static func _find_cells(shape_rows: PackedStringArray, symbol: String) -> Array[Vector2i]:
	var found_cells: Array[Vector2i] = []
	for row_index in shape_rows.size():
		for column_index in shape_rows[row_index].length():
			if shape_rows[row_index][column_index] == symbol:
				found_cells.append(Vector2i(column_index, row_index))
	return found_cells


## Die kleinste Spalte und die kleinste Zeile der Zellen (die Liste darf nicht leer sein).
static func _find_origin(cells: Array[Vector2i]) -> Vector2i:
	var origin := cells[0]
	for cell in cells:
		origin = Vector2i(mini(origin.x, cell.x), mini(origin.y, cell.y))
	return origin


## Ein Rahmen ist offen, wenn ein Bonusfeld waagerecht oder senkrecht an ein "." oder an den Rand
## des Rasters grenzt: Ein Item könnte dann halb im Rahmen liegen. Leer, wenn alles geschlossen ist.
static func _describe_open_frame_problem(
	shape_rows: PackedStringArray, bonus_cells: Array[Vector2i]
) -> String:
	for bonus_cell in bonus_cells:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var neighbour := bonus_cell + step
			var is_outside := (
				neighbour.y < 0
				or neighbour.y >= shape_rows.size()
				or neighbour.x < 0
				or neighbour.x >= shape_rows[0].length()
			)
			if is_outside or shape_rows[neighbour.y][neighbour.x] == EMPTY_SYMBOL:
				return (
					"der Rahmen ist offen: Das Bonusfeld in Spalte %d, Zeile %d grenzt an ein Feld ohne Rahmen"
					% [bonus_cell.x, bonus_cell.y]
				)
	return ""

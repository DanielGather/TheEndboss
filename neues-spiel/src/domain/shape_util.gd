class_name ShapeUtil
extends RefCounted
## Die eine Stelle, die Formen verwandelt (Drehen und Spiegeln). Alles, was die belegten Zellen
## eines Items braucht (Raster-Logik, Anzeige, Vorschau), geht über `transform_cells`.


## Spiegelt (optional) und dreht eine Form und normalisiert sie danach auf (0, 0). Reihenfolge:
## erst spiegeln (an der senkrechten Achse, links wird rechts), dann im Uhrzeigersinn drehen.
## Die übergebene Liste bleibt unverändert; eine leere Liste bleibt leer.
static func transform_cells(
	cells: Array[Vector2i], quarter_turns: int, is_mirrored: bool
) -> Array[Vector2i]:
	var transformed_cells: Array[Vector2i] = cells.duplicate()
	if transformed_cells.is_empty():
		return transformed_cells

	if is_mirrored:
		var mirrored_cells: Array[Vector2i] = []
		for cell in transformed_cells:
			mirrored_cells.append(Vector2i(-cell.x, cell.y))
		transformed_cells = mirrored_cells

	for _turn in quarter_turns:
		var turned_cells: Array[Vector2i] = []
		for cell in transformed_cells:
			turned_cells.append(Vector2i(-cell.y, cell.x))
		transformed_cells = turned_cells
	return ItemShape.normalize_cells(transformed_cells)

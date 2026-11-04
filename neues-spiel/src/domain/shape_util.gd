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
	if cells.is_empty():
		return cells.duplicate()
	return ItemShape.normalize_cells(_transform_unnormalized(cells, quarter_turns, is_mirrored))


## Wie `transform_cells`, für die Bonusfelder eines Rahmens: Sie bekommen dieselbe Verschiebung wie
## die Rahmenfelder (`frame_cells`), nicht ihre eigene. So bleibt jedes Bonusfeld an seinem Platz im
## Rahmen, egal wie gedreht oder gespiegelt wird.
static func transform_bonus_cells(
	frame_cells: Array[Vector2i],
	bonus_cells: Array[Vector2i],
	quarter_turns: int,
	is_mirrored: bool
) -> Array[Vector2i]:
	if bonus_cells.is_empty() or frame_cells.is_empty():
		return bonus_cells.duplicate()

	var moved_frame_cells := _transform_unnormalized(frame_cells, quarter_turns, is_mirrored)
	var frame_origin := moved_frame_cells[0]
	for moved_cell in moved_frame_cells:
		frame_origin = Vector2i(
			mini(frame_origin.x, moved_cell.x), mini(frame_origin.y, moved_cell.y)
		)

	var moved_bonus_cells: Array[Vector2i] = []
	for moved_cell in _transform_unnormalized(bonus_cells, quarter_turns, is_mirrored):
		moved_bonus_cells.append(moved_cell - frame_origin)
	return moved_bonus_cells


static func _transform_unnormalized(
	cells: Array[Vector2i], quarter_turns: int, is_mirrored: bool
) -> Array[Vector2i]:
	var transformed_cells: Array[Vector2i] = cells.duplicate()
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
	return transformed_cells

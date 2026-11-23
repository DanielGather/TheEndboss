class_name FrameOutline
extends RefCounted
## Die Außenkanten einer Rahmen-Fläche als Linien (PRD_Rahmen_Umrandung 4): Kanten zu einer Zelle,
## die nicht zur Fläche gehört. Raster (`FrameBonusLayer`) und Formvorschau
## (`FramePatternPreview`) zeichnen damit dieselbe goldene Umrandung.


## Je Außenkante ein Paar von Punkten in Pixeln; `origin` ist die linke obere Ecke der Zelle 0, 0.
static func get_outer_edges(
	cells: Array[Vector2i], cell_edge: float, origin: Vector2 = Vector2.ZERO
) -> Array[PackedVector2Array]:
	var edges: Array[PackedVector2Array] = []
	var neighbours: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for cell in cells:
		var rect := Rect2(origin + Vector2(cell) * cell_edge, Vector2.ONE * cell_edge)
		var corners: Array[Vector2] = [
			rect.position,
			rect.position + Vector2(rect.size.x, 0.0),
			rect.end,
			rect.position + Vector2(0.0, rect.size.y),
		]
		for side in 4:
			if cells.has(cell + neighbours[side]):
				continue
			edges.append(PackedVector2Array([corners[side], corners[(side + 1) % 4]]))
	return edges

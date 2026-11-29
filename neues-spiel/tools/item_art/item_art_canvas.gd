class_name ItemArtCanvas
extends Node2D
## Zeichnet ein Bild des Katalogs in seinen SubViewport. Der Ursprung liegt in der Mitte der Form,
## eine Rasterzelle ist 64 logische Einheiten breit.

const UNITS_PER_CELL: float = 64.0

var entry: ItemArtEntry = null
## Kantenlänge einer Rasterzelle im Viewport, in Pixeln.
var pixels_per_cell: float = 88.0
## Nach dem Zeichnen: so viele Formen ließen sich nicht füllen (siehe `ItemArtPainter`).
var skipped_shape_count: int = 0


func _draw() -> void:
	if entry == null:
		return
	var painter := ItemArtPainter.new()
	var pixels_per_unit := pixels_per_cell / UNITS_PER_CELL
	var center := Vector2(entry.get_column_count(), entry.get_row_count()) * pixels_per_cell * 0.5
	painter.begin(self, Transform2D(0.0, Vector2(pixels_per_unit, pixels_per_unit), 0.0, center))
	ItemArtDrawer.draw(painter, entry)
	skipped_shape_count = painter.skipped_shape_count
	draw_set_transform_matrix(Transform2D.IDENTITY)

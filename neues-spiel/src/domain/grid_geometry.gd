class_name GridGeometry
extends RefCounted
## Reine Geometrie fürs Ziehen von Items (gridGeometry.ts in TheIdle, keine Node-Zugriffe, damit
## testbar). Zellen und Größen sind `Vector2i` (x = Spalte, y = Zeile), Zeiger und Ursprung des
## Rasters `Vector2` in Pixeln.
##
## Nicht portiert, weil Godot es übernimmt: `isPointerInside` (welches Raster unter dem Zeiger
## liegt, entscheidet Godot beim Aufruf von `_can_drop_data`) und `placeTooltip` (Godot setzt und
## begrenzt den Tooltip selbst).


## Breite und Höhe einer Form in Zellen (x = Spalten, y = Zeilen). Eine Form ohne Zellen hat keine
## Ausdehnung.
static func get_shape_bounds(shape: Array[Vector2i]) -> Vector2i:
	var bounds := Vector2i.ZERO
	for cell in shape:
		bounds = Vector2i(maxi(bounds.x, cell.x + 1), maxi(bounds.y, cell.y + 1))
	return bounds


## Linke obere Rasterzelle für ein Item, dessen Mitte am Zeiger hängt. `board_origin` ist die
## linke obere Ecke des Rasters im selben Koordinatensystem wie `pointer`. Die Zelle kann außerhalb
## des Rasters liegen: Die Platzierungsprüfung lehnt das ab. Gerundet wird wie `Math.round`
## (.5 immer nach oben, -0,5 wird 0), siehe `floori(x + 0.5)` in PATTERNS 7.
static func pointer_to_grid_position(
	pointer: Vector2, board_origin: Vector2, cell_size_px: float, bounds: Vector2i
) -> Vector2i:
	var column := _round_half_up((pointer.x - board_origin.x) / cell_size_px - bounds.x / 2.0)
	var row := _round_half_up((pointer.y - board_origin.y) / cell_size_px - bounds.y / 2.0)
	return Vector2i(column, row)


static func _round_half_up(value: float) -> int:
	return floori(value + 0.5)

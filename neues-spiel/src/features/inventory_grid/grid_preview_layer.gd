class_name GridPreviewLayer
extends Control
## Die Vorschau über den Items eines Rasters (`item-grid__preview-cell` in index.css, TheIdle): die
## Zielzellen des gezogenen Items, grün wenn es dort passt, rot wenn nicht. Sie liegt als letztes
## Kind über den Items und fängt keine Maus ab (`mouse_filter` IGNORE). Welche Zellen und welche
## Farbe, sagt das Raster (`show_cells`); die Schicht kennt weder Spielstand noch Regeln.

## Die Zellen, die gezeichnet werden (Spalte, Zeile im Raster). Leer = keine Vorschau.
var cells: Array[Vector2i] = []
## Die Farbe aller Zellen.
var color: Color = Color.TRANSPARENT

var _cell_size_px: float = 1.0
var _origin: Vector2 = Vector2.ZERO


## Kantenlänge einer Zelle und linke obere Ecke der Zelle 0,0 im Raster (hinter dem Rahmen).
func configure(cell_size_px: int, origin: Vector2) -> void:
	_cell_size_px = float(cell_size_px)
	_origin = origin
	queue_redraw()


func show_cells(new_cells: Array[Vector2i], new_color: Color) -> void:
	cells = new_cells
	color = new_color
	queue_redraw()


func clear() -> void:
	cells = []
	queue_redraw()


func _draw() -> void:
	for cell in cells:
		var cell_rect := Rect2(_origin + Vector2(cell) * _cell_size_px, Vector2.ONE * _cell_size_px)
		draw_rect(cell_rect, color)

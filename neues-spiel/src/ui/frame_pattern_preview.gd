class_name FramePatternPreview
extends Control
## Kleine Vorschau der Form eines Rahmens: Rahmenfelder in der Rahmenfarbe, Bonusfelder getönt mit
## dünner Linie, dazwischen leer (PRD Juwelier 9.4). Gezeichnet wird aus `ItemShape.get_cells()` und
## `get_bonus_cells()`; Farben und Feldgröße stehen in der `FrameUiConfig`. Der Baustein kennt
## weder Spielstand noch Item, er zeigt nur die Form, die er bekommt.

## Farben und Feldgröße.
@export var ui_config: FrameUiConfig

## Kantenlänge eines Felds in Pixeln; 0 = die der `FrameUiConfig`.
@export var cell_size_px: int = 0
## Zeichnet hinter der Form das Raster aller Felder des umschließenden Rechtecks, damit man die
## belegten Felder zählen kann.
@export var show_grid: bool = false
## Farbe der Felder von Items, die kein Rahmen sind; durchsichtig = die Rahmenfarbe.
var item_color: Color = Color.TRANSPARENT

var _frame_cells: Array[Vector2i] = []
var _bonus_cells: Array[Vector2i] = []
var _bounds: Vector2i = Vector2i.ZERO


## Zeigt diese Form. Eine Form ohne Zellen zeigt nichts.
func show_shape(shape: ItemShape) -> void:
	_frame_cells = shape.get_cells()
	_bonus_cells = shape.get_bonus_cells()
	var bounds := Vector2i.ZERO
	for cell in _frame_cells + _bonus_cells:
		bounds = Vector2i(maxi(bounds.x, cell.x + 1), maxi(bounds.y, cell.y + 1))
	_bounds = bounds
	custom_minimum_size = Vector2(bounds) * float(_get_cell_edge())
	queue_redraw()


## Die Rahmenfelder, die gerade gezeigt werden.
func get_frame_cells() -> Array[Vector2i]:
	return _frame_cells


## Die Bonusfelder, die gerade gezeigt werden.
func get_bonus_cells() -> Array[Vector2i]:
	return _bonus_cells


func _draw() -> void:
	var cell_edge := float(_get_cell_edge())
	var cell_color := ui_config.frame_color if item_color.a <= 0.0 else item_color
	if show_grid:
		_draw_grid(cell_edge)
	for bonus_cell in _bonus_cells:
		var bonus_rect := Rect2(Vector2(bonus_cell) * cell_edge, Vector2(cell_edge, cell_edge))
		draw_rect(bonus_rect, ui_config.bonus_cell_color)
		if ui_config.preview_bonus_border_px > 0:
			draw_rect(
				bonus_rect.grow(-ui_config.preview_bonus_border_px / 2.0),
				ui_config.frame_color,
				false,
				float(ui_config.preview_bonus_border_px)
			)
	for frame_cell in _frame_cells:
		draw_rect(Rect2(Vector2(frame_cell) * cell_edge, Vector2(cell_edge, cell_edge)), cell_color)


func _draw_grid(cell_edge: float) -> void:
	for column in _bounds.x:
		for row in _bounds.y:
			var grid_rect := Rect2(Vector2(column, row) * cell_edge, Vector2(cell_edge, cell_edge))
			draw_rect(grid_rect.grow(-0.5), ui_config.preview_grid_color, false, 1.0)


func _get_cell_edge() -> int:
	return cell_size_px if cell_size_px > 0 else ui_config.preview_cell_size_px

class_name FramePatternPreview
extends Control
## Kleine Vorschau der Form eines Items. Ein Rahmen zeigt nur seine Fläche, getönt und mit der
## goldenen Umrandung (Daniel 23.11.2026; Typ und Farbe sind noch nicht gewürfelt;
## seine Rahmenfelder belegen nirgends etwas),
## jedes andere Item seine Felder. Gezeichnet wird aus `ItemShape.get_cells()` und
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
	for cell in _get_drawn_cells():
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
	if _bonus_cells.is_empty():
		for item_cell in _frame_cells:
			draw_rect(Rect2(Vector2(item_cell) * cell_edge, Vector2.ONE * cell_edge), cell_color)
		return
	var area_cells := _get_drawn_cells()
	for area_cell in area_cells:
		draw_rect(
			Rect2(Vector2(area_cell) * cell_edge, Vector2.ONE * cell_edge),
			ui_config.bonus_cell_color
		)
	for edge in FrameOutline.get_outer_edges(area_cells, cell_edge):
		draw_line(edge[0], edge[1], ui_config.outline_color, ui_config.outline_width_px)


## Was gezeichnet wird: bei einem Rahmen seine Fläche (in die Ecke oben links gerückt), sonst die
## Felder des Items.
func _get_drawn_cells() -> Array[Vector2i]:
	if _bonus_cells.is_empty():
		return _frame_cells
	var corner := _bonus_cells[0]
	for cell in _bonus_cells:
		corner = Vector2i(mini(corner.x, cell.x), mini(corner.y, cell.y))
	var area_cells: Array[Vector2i] = []
	for cell in _bonus_cells:
		area_cells.append(cell - corner)
	return area_cells


func _draw_grid(cell_edge: float) -> void:
	for column in _bounds.x:
		for row in _bounds.y:
			var grid_rect := Rect2(Vector2(column, row) * cell_edge, Vector2(cell_edge, cell_edge))
			draw_rect(grid_rect.grow(-0.5), ui_config.preview_grid_color, false, 1.0)


func _get_cell_edge() -> int:
	return cell_size_px if cell_size_px > 0 else ui_config.preview_cell_size_px

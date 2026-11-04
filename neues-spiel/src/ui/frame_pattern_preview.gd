class_name FramePatternPreview
extends Control
## Kleine Vorschau der Form eines Rahmens: Rahmenfelder in der Rahmenfarbe, Bonusfelder getönt mit
## dünner Linie, dazwischen leer (PRD Juwelier 9.4). Gezeichnet wird aus `ItemShape.get_cells()` und
## `get_bonus_cells()`; Farben und Feldgröße stehen in der `FrameUiConfig`. Der Baustein kennt
## weder Spielstand noch Item, er zeigt nur die Form, die er bekommt.

## Farben und Feldgröße.
@export var ui_config: FrameUiConfig

var _frame_cells: Array[Vector2i] = []
var _bonus_cells: Array[Vector2i] = []


## Zeigt diese Form. Eine Form ohne Zellen zeigt nichts.
func show_shape(shape: ItemShape) -> void:
	_frame_cells = shape.get_cells()
	_bonus_cells = shape.get_bonus_cells()
	var bounds := Vector2i.ZERO
	for cell in _frame_cells + _bonus_cells:
		bounds = Vector2i(maxi(bounds.x, cell.x + 1), maxi(bounds.y, cell.y + 1))
	custom_minimum_size = Vector2(bounds) * float(ui_config.preview_cell_size_px)
	queue_redraw()


## Die Rahmenfelder, die gerade gezeigt werden.
func get_frame_cells() -> Array[Vector2i]:
	return _frame_cells


## Die Bonusfelder, die gerade gezeigt werden.
func get_bonus_cells() -> Array[Vector2i]:
	return _bonus_cells


func _draw() -> void:
	var cell_edge := float(ui_config.preview_cell_size_px)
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
		draw_rect(
			Rect2(Vector2(frame_cell) * cell_edge, Vector2(cell_edge, cell_edge)),
			ui_config.frame_color
		)

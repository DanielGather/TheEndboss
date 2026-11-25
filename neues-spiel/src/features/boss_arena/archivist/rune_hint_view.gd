class_name RuneHintView
extends Node2D
## Das schwache Schimmern eines leuchtenden Runenfelds außerhalb des Lichts (PRD Boss4_Archivar,
## Abschnitt 5.3), über der Dunkelheit.

var _rect: Rect2 = Rect2()
var _color: Color = Color.WHITE


## Leeres Rechteck = nichts.
func show_hint(rect: Rect2, color: Color) -> void:
	_rect = rect
	_color = color
	queue_redraw()


func _draw() -> void:
	if _rect.has_area():
		draw_rect(_rect, _color)

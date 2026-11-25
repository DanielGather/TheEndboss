class_name ScreenFade
extends Node2D
## Füllt das Bild mit einer Farbe, die ausläuft (PRD Boss4_Archivar, Abschnitte 5.8 und 5.9):
## schwarz beim Sturz, hell am Ausgang.

var _color: Color = Color.BLACK
var _duration_ms: float = 1.0
var _remaining_ms: float = 0.0
var _rect: Rect2 = Rect2()


func play(color: Color, duration_ms: float) -> void:
	_color = color
	_duration_ms = duration_ms
	_remaining_ms = duration_ms


func stop() -> void:
	_remaining_ms = 0.0
	queue_redraw()


## Ein Frame; `rect` ist der sichtbare Bereich.
func advance(delta_ms: float, rect: Rect2) -> void:
	_rect = rect
	_remaining_ms = maxf(0.0, _remaining_ms - delta_ms)
	queue_redraw()


func is_shown() -> bool:
	return _remaining_ms > 0.0


func _draw() -> void:
	if _remaining_ms > 0.0:
		draw_rect(_rect.grow(_rect.size.x), Color(_color, _color.a * _remaining_ms / _duration_ms))

class_name ChestFallbackShape
extends Node2D
## Ersatz für das Bild einer Truhe (PRD_Beute_Fortschrittskette 8.5), damit alles ohne Grafik
## testbar bleibt: ein Rechteck mit abgesetztem Deckel in der Farbe der Stufe, mittig um den
## Ursprung.

## Anteil der Höhe, den der Deckel einnimmt.
const LID_SHARE: float = 0.35
## Seitenverhältnis Breite zu Höhe.
const WIDTH_PER_HEIGHT: float = 1.15

var _height_px: float = 0.0
var _color: Color = Color.WHITE


func setup(height_px: float, color: Color) -> void:
	_height_px = height_px
	_color = color
	queue_redraw()


func _draw() -> void:
	var width := _height_px * WIDTH_PER_HEIGHT
	var top_left := Vector2(-width / 2.0, -_height_px / 2.0)
	var lid_height := _height_px * LID_SHARE
	draw_rect(Rect2(top_left, Vector2(width, lid_height)), _color.lightened(0.25))
	draw_rect(
		Rect2(top_left + Vector2(0.0, lid_height), Vector2(width, _height_px - lid_height)), _color
	)

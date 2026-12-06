class_name DamageChartSwatch
extends Control
## Eine Linienprobe vor jedem Schalter unter dem DPS-Verlauf: ein waagrechtes Stück der Linie in
## ihrer Farbe und Strichart, damit man sie im Diagramm wiederfindet (Farbe ist nie die einzige
## Unterscheidung).

var _color: Color = Color.WHITE
var _dash_px: float = 0.0
var _gap_px: float = 0.0
var _width_px: float = 2.0


func show_line(color: Color, dash_px: float, gap_px: float, width_px: float) -> void:
	_color = color
	_dash_px = dash_px
	_gap_px = gap_px
	_width_px = width_px
	queue_redraw()


func get_color() -> Color:
	return _color


func get_dash_px() -> float:
	return _dash_px


func _draw() -> void:
	var y := size.y / 2.0
	var points := PackedVector2Array([Vector2(0.0, y), Vector2(size.x, y)])
	var segments := DamageChartPath.dash_segments(points, _dash_px, _gap_px)
	DamageChartPath.draw_segments(self, segments, _color, _width_px)

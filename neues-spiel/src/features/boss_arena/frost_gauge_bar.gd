class_name FrostGaugeBar
extends EntityHealthBar
## Die Frostleiste unter der Lebensleiste des Bosses (PRD Elemente und Zustände 6.5 und 6.6): Ihre
## Füllung ist Eis, das sichtbar zufriert, mit schrägen Facetten und einer gezackten Eiskante am
## Ende der Füllung. Ist der Boss spröde, läuft sie leer und Risse ziehen sich hindurch (Form, nicht
## nur Farbe). Maße und Farben aus der `StatusEffectConfig`.

## Die Farben und Abstände von Facetten, Kante und Rissen.
var look: StatusEffectConfig = null
## Ist der Boss spröde (Risse statt Eiskante)?
var is_brittle: bool = false


func _draw() -> void:
	super._draw()
	if look == null or not has_config() or not has_fill():
		return
	var fill := get_fill_rect()
	_draw_facets(fill)
	if is_brittle:
		_draw_cracks(fill)
	else:
		_draw_frozen_edge(fill)


## Schräge Facetten über die Füllung, im Abstand `frost_bar_facet_spacing`.
func _draw_facets(fill: Rect2) -> void:
	var slant := fill.size.y * 0.6
	var x := fill.position.x + look.frost_bar_facet_spacing
	while x < fill.end.x:
		var top := Vector2(x, fill.position.y)
		var bottom := Vector2(maxf(fill.position.x, x - slant), fill.end.y)
		draw_line(top, bottom, look.frost_bar_crystal_color, 1.0, true)
		x += look.frost_bar_facet_spacing


## Die gezackte Eiskante am Ende der Füllung: Die Leiste friert dort weiter zu.
func _draw_frozen_edge(fill: Rect2) -> void:
	var spike := fill.size.y * 0.8
	var half := fill.size.y / 2.0
	var points := PackedVector2Array(
		[
			Vector2(fill.end.x, fill.position.y),
			Vector2(fill.end.x + spike, fill.position.y + half * 0.5),
			Vector2(fill.end.x + spike * 0.4, fill.position.y + half),
			Vector2(fill.end.x + spike, fill.end.y - half * 0.4),
			Vector2(fill.end.x, fill.end.y),
		]
	)
	draw_colored_polygon(points, look.frost_bar_crystal_color)


## Ein Riss im Zickzack durch die Füllung.
func _draw_cracks(fill: Rect2) -> void:
	var points := PackedVector2Array()
	var x := fill.position.x
	var index := 0
	while x <= fill.end.x:
		var y := fill.position.y + fill.size.y * (0.2 if index % 2 == 0 else 0.8)
		points.append(Vector2(x, y))
		x += look.frost_bar_facet_spacing * 1.5
		index += 1
	if points.size() >= 2:
		draw_polyline(points, look.brittle_crack_color, 1.0, true)

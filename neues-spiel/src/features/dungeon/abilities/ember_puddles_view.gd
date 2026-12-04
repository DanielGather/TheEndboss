class_name EmberPuddlesView
extends Node2D
## Die Feuerpfützen des Talents Glutsamen (`EmberPuddleField`): je Pfütze ein gefüllter Kreis mit
## Rand, der mit der verbleibenden Zeit verblasst; Farben aus dem Effekt der Pfütze. Liegt in
## eigener Tiefe unter den Gegnern (`z_index` aus dem Effekt, nicht relativ zum Feuerball). Zeichnet
## nur.

## Wie fein ein Rand gezeichnet wird (Zahl der Streckenstücke; reine Zeichen-Auflösung).
const ARC_POINT_COUNT: int = 48

## Im Boss-Kampf gilt die Tiefe `arena_z_index` des Effekts (der Boden der Arena liegt auf 0).
var uses_arena_depth: bool = false

var _puddles: Array[EmberPuddle] = []


func _ready() -> void:
	z_as_relative = false


## Zeigt diese Pfützen (eine leere Liste nach einer leeren zeichnet nichts neu).
func show_puddles(puddles: Array[EmberPuddle]) -> void:
	if puddles.is_empty() and _puddles.is_empty():
		return
	_puddles = puddles.duplicate()
	if not _puddles.is_empty():
		var spec := _puddles[0].spec
		z_index = spec.arena_z_index if uses_arena_depth else spec.z_index
	queue_redraw()


func get_shown_count() -> int:
	return _puddles.size()


func _draw() -> void:
	for puddle in _puddles:
		var fade := puddle.get_remaining_fraction()
		var fill := puddle.spec.fill_color
		fill.a *= fade
		var edge := puddle.spec.edge_color
		edge.a *= fade
		draw_circle(puddle.position, puddle.radius_px, fill)
		if puddle.spec.edge_width_px > 0.0:
			draw_arc(
				puddle.position,
				puddle.radius_px,
				0.0,
				TAU,
				ARC_POINT_COUNT,
				edge,
				puddle.spec.edge_width_px,
				true
			)

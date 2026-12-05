class_name EmberPuddlesView
extends Node2D
## Die Feuerpfützen des Talents Glutsamen (`EmberPuddleField`): je Pfütze ein gefüllter Kreis mit
## Rand, der mit der verbleibenden Zeit verblasst; Farben aus dem Effekt der Pfütze. Liegt in
## eigener Tiefe unter den Gegnern (`z_index` aus dem Effekt, nicht relativ zum Feuerball). Der
## Boden der Rune Verweilen glüht dazu und pulsiert langsam (`FirePuddleParams.glow_alpha`).
## Zeichnet nur.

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
		if puddle.spec.glow_alpha > 0.0:
			_draw_glow(puddle, fade)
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


## Das Glühen über dem Boden: ein weicher Verlauf in der Randfarbe, der mit der Zeit pulsiert und
## verblasst.
func _draw_glow(puddle: EmberPuddle, fade: float) -> void:
	var glow := puddle.spec.edge_color
	glow.a = get_glow_alpha(puddle) * fade
	StartSpellFx.draw_glow(self, puddle.position, puddle.radius_px * 1.15, glow)


## Die Deckkraft des Glühens dieses Bodens jetzt, ohne das Verblassen (0 ohne Glühen).
static func get_glow_alpha(puddle: EmberPuddle) -> float:
	var spec := puddle.spec
	var age_s := (puddle.duration_ms - puddle.remaining_ms) / 1000.0
	var wave := 0.5 + 0.5 * sin(TAU * spec.glow_pulse_per_s * age_s)
	return spec.glow_alpha * (1.0 - spec.glow_pulse_amount * wave)

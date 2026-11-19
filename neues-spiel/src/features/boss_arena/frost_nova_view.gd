class_name FrostNovaView
extends Node2D
## Die Warnung der Frostnova, „Der Winter“ (PRD Boss2_Deathknight 3.4): Solange sie warnt, färbt
## sich die ganze Arena weiß, bis auf den freien Kreis; die Fläche wird mit der Warnung deckender
## (Alpha der Config mal Fortschritt), der Rand um den Kreis ist voll sichtbar. Die Fläche besteht
## aus waagerechten Streifen links und rechts des Kreises (`strip_height`), weil Godot keine Fläche
## mit Loch zeichnet. Dazu zeigt sie die Frostblitze in der Luft (Kreis mit Schweif), auch wenn das
## Eis schon weg ist. Die Szene führt nur aus: Sie zeigt, was ihr `show_nova` sagt. Sie liegt im
## Ursprung der Arena und fängt keine Klicks (ein `Node2D`).

var _config: FrostNovaConfig = null
var _safe_center: Vector2
var _safe_radius: float = 0.0
var _arena_size: Vector2 = Vector2.ZERO
var _progress: float = 0.0
var _is_showing: bool = false
var _bolts: Array[ArcaneOrb] = []


## Farben, Randbreite und Streifenhöhe aus der Config der Frostnova.
func setup(config: FrostNovaConfig) -> void:
	_config = config
	queue_redraw()


## Zeigt die Warnung dieser Frostnova über einer Arena dieser Größe, solange sie warnt oder das Eis
## liegt, und ihre Frostblitze.
func show_nova(nova: FrostNovaAbility, arena_size: Vector2) -> void:
	_is_showing = nova.is_busy()
	_safe_center = nova.get_safe_center()
	_safe_radius = nova.get_safe_radius()
	_arena_size = arena_size
	_progress = nova.get_warning_progress()
	_bolts = nova.get_bolts()
	queue_redraw()


func is_showing() -> bool:
	return _is_showing


## So viele Frostblitze zeigt sie gerade.
func get_bolt_count() -> int:
	return _bolts.size()


## Die Farbe, in der die Fläche jetzt gezeichnet wird.
func get_current_color() -> Color:
	var color := _config.frozen_color
	return Color(color.r, color.g, color.b, color.a * _progress)


## Die Rechtecke der gefrorenen Fläche: je Streifen eins links und eins rechts des Kreises, ganz
## über und unter ihm eins über die volle Breite.
func get_frozen_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var strip := _config.strip_height
	var y := 0.0
	while y < _arena_size.y:
		var height := minf(strip, _arena_size.y - y)
		var middle_y := y + height / 2.0
		var dy := absf(middle_y - _safe_center.y)
		if dy >= _safe_radius:
			rects.append(Rect2(0.0, y, _arena_size.x, height))
		else:
			var half_chord := sqrt(_safe_radius * _safe_radius - dy * dy)
			var left := _safe_center.x - half_chord
			var right := _safe_center.x + half_chord
			if left > 0.0:
				rects.append(Rect2(0.0, y, left, height))
			if right < _arena_size.x:
				rects.append(Rect2(right, y, _arena_size.x - right, height))
		y += strip
	return rects


func _draw() -> void:
	if _is_showing:
		var color := get_current_color()
		for rect in get_frozen_rects():
			draw_rect(rect, color)
		draw_arc(_safe_center, _safe_radius, 0.0, TAU, 96, _config.edge_color, _config.edge_width)
	for bolt in _bolts:
		_draw_bolt(bolt)


## Ein Blitz: halb durchsichtiger Schweif gegen die Flugrichtung, Kreis in der Farbe, heller Kern.
func _draw_bolt(bolt: ArcaneOrb) -> void:
	var color := _config.bolt_color
	var tail := bolt.position - bolt.velocity.normalized() * _config.bolt_trail_length
	draw_line(tail, bolt.position, Color(color, color.a * 0.4), _config.bolt_radius)
	draw_circle(bolt.position, _config.bolt_radius, color)
	draw_circle(bolt.position, _config.bolt_radius * 0.5, Color.WHITE)

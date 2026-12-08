class_name SpellCarriersView
extends Node2D
## Zeigt die Träger der Entwicklungen (PRD Karten, Builds und Entwicklungen 9.4): Glutkugeln des
## Feuerkranzes und Blitzkugeln, beide mit weichem, pulsierendem Schein (additiv gemischt), die
## Blitzkugeln mit zuckenden Funken. Alles in einem Zeichenaufruf, kein Knoten je Kugel. Nur
## Optik; das Aussehen steht in `SpellCarriersLook`.

var _look: SpellCarriersLook
var _orbs: Array[Vector2] = []
var _balls: Array[Vector2] = []
var _age_s: float = 0.0
var _spark_seed: int = 0


static func create(look: SpellCarriersLook) -> SpellCarriersView:
	var view := SpellCarriersView.new()
	view._look = look
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	view.material = additive
	return view


## Zeigt die Kugeln dieses Bildes.
func show_carriers(delta_ms: float, orbs: Array[Vector2], balls: Array[Vector2]) -> void:
	_age_s += delta_ms / 1000.0
	_spark_seed += 1
	if orbs.is_empty() and balls.is_empty() and _orbs.is_empty() and _balls.is_empty():
		return
	_orbs = orbs
	_balls = balls
	queue_redraw()


## Wie viele Kugeln gerade gezeichnet werden (zum Prüfen).
func get_carrier_count() -> int:
	return _orbs.size() + _balls.size()


func _draw() -> void:
	if _look == null:
		return
	var pulse := 1.0 + sin(_age_s * TAU * _look.pulse_per_s) * _look.pulse_amount
	for orb in _orbs:
		_draw_glow(orb, _look.orb_radius_px * pulse, _look.orb_glow_color, _look.orb_core_color)
	for ball in _balls:
		_draw_glow(ball, _look.ball_radius_px * pulse, _look.ball_glow_color, _look.ball_core_color)
		_draw_sparks(ball)


func _draw_glow(center: Vector2, radius: float, glow: Color, core: Color) -> void:
	for layer in _look.glow_layers:
		var share := 1.0 - float(layer) / _look.glow_layers
		var layer_radius := radius * lerpf(1.0, _look.glow_scale, share)
		draw_circle(
			center, layer_radius, Color(glow, 0.5 / _look.glow_layers * (1.0 - share * 0.5))
		)
	draw_circle(center, radius, Color(core, 0.9))


func _draw_sparks(center: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([floori(_spark_seed / 3.0), center.snapped(Vector2.ONE * 4.0)])
	var reach := _look.ball_radius_px * _look.glow_scale
	for _spark in _look.ball_spark_count:
		var points := PackedVector2Array([center])
		var angle := rng.randf() * TAU
		for step in 3:
			var distance := reach * (step + 1) / 3.0
			var bend := rng.randf_range(-0.5, 0.5)
			points.append(center + Vector2.from_angle(angle + bend) * distance)
		draw_polyline(points, Color(_look.ball_glow_color, 0.8), 1.5)

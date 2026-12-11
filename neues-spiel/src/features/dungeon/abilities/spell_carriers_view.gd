class_name SpellCarriersView
extends Node2D
## Zeigt die Träger der Entwicklungen (PRD Karten, Builds und Entwicklungen 9.4): Glutkugeln des
## Feuerkranzes und Blitzkugeln, beide mit weichem, pulsierendem Schein (additiv gemischt), die
## Blitzkugeln mit zuckenden Funken. Alles in einem Zeichenaufruf, kein Knoten je Kugel. Nur
## Optik; das Aussehen steht in `SpellCarriersLook`.

var _look: SpellCarriersLook
var _orbs: Array[Vector2] = []
var _balls: Array[Vector2] = []
var _markers: Array[CarrierMarker] = []
var _age_s: float = 0.0
var _spark_seed: int = 0


static func create(look: SpellCarriersLook) -> SpellCarriersView:
	var view := SpellCarriersView.new()
	view._look = look
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	view.material = additive
	return view


## Zeigt die Kugeln und die übrigen Träger (Spiegel, Steine, Türme …) dieses Bildes.
func show_carriers(
	delta_ms: float, orbs: Array[Vector2], balls: Array[Vector2], markers: Array[CarrierMarker] = []
) -> void:
	_age_s += delta_ms / 1000.0
	_spark_seed += 1
	var is_empty := orbs.is_empty() and balls.is_empty() and markers.is_empty()
	if is_empty and get_carrier_count() == 0:
		return
	_orbs = orbs
	_balls = balls
	_markers = markers
	queue_redraw()


## Wie viele Träger gerade gezeichnet werden (zum Prüfen).
func get_carrier_count() -> int:
	return _orbs.size() + _balls.size() + _markers.size()


func _draw() -> void:
	if _look == null:
		return
	var pulse := 1.0 + sin(_age_s * TAU * _look.pulse_per_s) * _look.pulse_amount
	for orb in _orbs:
		_draw_glow(orb, _look.orb_radius_px * pulse, _look.orb_glow_color, _look.orb_core_color)
	for ball in _balls:
		_draw_glow(ball, _look.ball_radius_px * pulse, _look.ball_glow_color, _look.ball_core_color)
		_draw_sparks(ball, _look.ball_radius_px, _look.ball_spark_count, _look.ball_glow_color)
	for marker in _markers:
		_draw_marker(marker, pulse)


## Ein Träger mit Schein, Kern in seiner Form (gedreht, wenn sein Look es will) und Funken.
func _draw_marker(marker: CarrierMarker, pulse: float) -> void:
	var look := _look.get_marker_look(marker.kind)
	if look == null:
		return
	var radius := look.radius_px * marker.scale * pulse
	_draw_glow(marker.position, radius, look.glow_color, look.core_color, false)
	var angle := deg_to_rad(look.spin_deg_per_s) * _age_s
	match look.shape:
		CarrierMarkerLook.Shape.CIRCLE:
			draw_circle(marker.position, radius, Color(look.core_color, 0.9))
		CarrierMarkerLook.Shape.DIAMOND:
			_draw_polygon_shape(marker.position, radius, 4, angle, look)
		CarrierMarkerLook.Shape.SQUARE:
			_draw_polygon_shape(marker.position, radius, 4, angle + PI / 4.0, look)
		CarrierMarkerLook.Shape.HEXAGON:
			_draw_polygon_shape(marker.position, radius, 6, angle, look)
	_draw_sparks(marker.position, radius, look.spark_count, look.glow_color)


## Ein Vieleck mit hellem Kern und farbigem Rand.
func _draw_polygon_shape(
	center: Vector2, radius: float, corners: int, angle: float, look: CarrierMarkerLook
) -> void:
	var points := PackedVector2Array()
	for corner in corners:
		points.append(center + Vector2.from_angle(angle + TAU * corner / corners) * radius)
	draw_colored_polygon(points, Color(look.core_color, 0.85))
	points.append(points[0])
	draw_polyline(points, Color(look.glow_color, 0.95), 2.0)


func _draw_glow(
	center: Vector2, radius: float, glow: Color, core: Color, with_core: bool = true
) -> void:
	for layer in _look.glow_layers:
		var share := 1.0 - float(layer) / _look.glow_layers
		var layer_radius := radius * lerpf(1.0, _look.glow_scale, share)
		draw_circle(
			center, layer_radius, Color(glow, 0.5 / _look.glow_layers * (1.0 - share * 0.5))
		)
	if with_core:
		draw_circle(center, radius, Color(core, 0.9))


func _draw_sparks(center: Vector2, radius: float, count: int, color: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([floori(_spark_seed / 3.0), center.snapped(Vector2.ONE * 4.0)])
	var reach := radius * _look.glow_scale
	for _spark in count:
		var points := PackedVector2Array([center])
		var angle := rng.randf() * TAU
		for step in 3:
			var distance := reach * (step + 1) / 3.0
			var bend := rng.randf_range(-0.5, 0.5)
			points.append(center + Vector2.from_angle(angle + bend) * distance)
		draw_polyline(points, Color(color, 0.8), 1.5)

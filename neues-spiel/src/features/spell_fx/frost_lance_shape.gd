class_name FrostLanceShape
extends Node2D
## Das Geschoss der Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), Kind von
## `FireballProjectile` an Stelle des Feuerballs: ein langer Eiskristall in Flugrichtung (Shader mit
## wanderndem Lichtband und Lichtbrechung), ein weiches Frostglühen und eine Nebelschleppe aus den
## letzten Positionen. Die Schleppe liegt in Bildschirm-Koordinaten (`top_level`), damit sie sich
## nicht mit dem Geschoss dreht. Viele Geschosse in der Luft: ohne Schleppe und ohne Brechung.
## Nur Darstellung.

## Wo der Kristall hinter dem Flugkopf beginnt und vor ihm endet, als Anteil seiner Länge.
const TAIL_SHARE: float = 0.68
const TIP_SHARE: float = 0.32

var _look: FrostLanceLook = null
var _crystal: Polygon2D = null
var _mist: Node2D = null
var _mist_points: PackedVector2Array = PackedVector2Array()
var _traveled_at_last_point: float = -INF


## Die Lanze mit diesem Look; `forward_rad` ist die Flugrichtung in den Koordinaten des Geschosses
## (gegen dessen Drehung), `size_scale` seine Größe. `is_simple`: ohne Schleppe und Brechung.
static func create(
	look: FrostLanceLook, forward_rad: float, size_scale: float, is_simple: bool
) -> FrostLanceShape:
	var shape := FrostLanceShape.new()
	shape.name = "FrostLance"
	shape._look = look
	shape.rotation = forward_rad
	shape.scale = Vector2.ONE * size_scale
	shape._crystal = shape._build_crystal(is_simple)
	shape.add_child(shape._crystal)
	if not is_simple and look.mist_point_count > 0:
		shape._mist = Node2D.new()
		shape._mist.name = "Mist"
		shape._mist.top_level = true
		shape._mist.show_behind_parent = true
		shape._mist.material = FireballEffectView.additive_material()
		shape._mist.draw.connect(shape._draw_mist)
		shape.add_child(shape._mist)
	shape.material = FireballEffectView.additive_material()
	return shape


## Ein Bild des Geschosses: `at` ist seine Lage in Bildschirm-Koordinaten, `traveled_px` seine
## Flugstrecke (alle `mist_spacing_px` ein neuer Nebelfleck).
func record(at: Vector2, traveled_px: float) -> void:
	if _mist == null:
		return
	if traveled_px - _traveled_at_last_point >= _look.mist_spacing_px:
		_traveled_at_last_point = traveled_px
		_mist_points.append(at)
		while _mist_points.size() > _look.mist_point_count:
			_mist_points.remove_at(0)
	_mist.queue_redraw()


## Wie viele Nebelflecken die Schleppe gerade hat.
func get_mist_point_count() -> int:
	return _mist_points.size()


## Die Ecken des Kristalls (Spitze vorn bei +x).
func get_crystal_polygon() -> PackedVector2Array:
	return _crystal.polygon


func _draw() -> void:
	StartSpellFx.draw_glow(self, Vector2.ZERO, _look.glow_radius_px, _look.glow_color)


func _draw_mist() -> void:
	var count := _mist_points.size()
	for index in count:
		var share := float(index + 1) / count
		var color := _look.mist_color
		color.a *= share
		var at := _mist.to_local(_mist_points[index])
		StartSpellFx.draw_glow(_mist, at, _look.mist_radius_px * (0.5 + 0.5 * share), color)


func _build_crystal(is_simple: bool) -> Polygon2D:
	var length := _look.crystal_length_px
	var half_width := _look.crystal_width_px / 2.0
	var tail := -length * TAIL_SHARE
	var tip := length * TIP_SHARE
	var points := PackedVector2Array(
		[
			Vector2(tail, 0.0),
			Vector2(tail + length * 0.22, -half_width),
			Vector2(tip - length * 0.3, -half_width * 0.8),
			Vector2(tip, 0.0),
			Vector2(tip - length * 0.3, half_width * 0.8),
			Vector2(tail + length * 0.22, half_width),
		]
	)
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(Vector2((point.x - tail) / length, (point.y + half_width) / (half_width * 2.0)))
	var crystal := Polygon2D.new()
	crystal.name = "Crystal"
	crystal.polygon = points
	crystal.uv = uvs
	crystal.antialiased = true
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://src/features/spell_fx/frost_lance_crystal.gdshader")
	crystal.material = shader_material
	crystal.set_instance_shader_parameter(&"edge_color", _look.edge_color)
	crystal.set_instance_shader_parameter(&"core_color", _look.core_color)
	crystal.set_instance_shader_parameter(&"glint_color", _look.glint_color)
	crystal.set_instance_shader_parameter(&"glint_per_s", _look.glint_per_s)
	crystal.set_instance_shader_parameter(
		&"refraction_px", 0.0 if is_simple else _look.refraction_px
	)
	return crystal

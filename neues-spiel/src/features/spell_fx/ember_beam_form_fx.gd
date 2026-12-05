class_name EmberBeamFormFx
extends Node2D
## Die Optik der Glutstrahl-Formen (PRD Talentbäume der Zauber 8, Etappe 13a), Kind der
## `EmberBeamView`, über den Linien des Strahls: der Flammenkegel des Schweißbrenners (Shader
## `ember_beam_torch.gdshader`), die Leuchtspuren hinter den kreisenden Strahlen des Leuchtfeuers
## samt dem Kreis ihrer Spitzen und der Kristall des Prismas, der am Ziel kreist und die
## Nebenstrahlen bricht (Kanten in den Farben ihrer Elemente). Werte aus dem `EmberBeamLook`;
## „Blitzen verringern“ dämpft Schein und Spuren. Nur Anzeige.

## Höchstens so viele Leuchtspuren (das Leuchtfeuer hat mit Gegenlicht zwei Strahlen).
const MAX_TRAILS: int = 4
## Die Leuchtspur beginnt so weit von der Figur (Anteil der Reichweite; reine Zeichen-Geometrie).
const TRAIL_INNER_SHARE: float = 0.08
const TORCH_SHADER: Shader = preload("res://src/features/spell_fx/ember_beam_torch.gdshader")

var _look: EmberBeamLook = null
var _cone: Polygon2D = null
## Die Leuchtspuren dieses Bilds: je Spur die Ecken und ihre Farben (gezeichnet in `_draw`).
var _trail_points: Array[PackedVector2Array] = []
var _trail_colors: Array[PackedColorArray] = []
var _form: EmberBeamTalents.Form = EmberBeamTalents.Form.NONE
var _is_on: bool = false
var _prism_center: Vector2 = Vector2.ZERO
var _prism_edges: Array[Color] = []
var _ring_center: Vector2 = Vector2.ZERO
var _ring_radius: float = 0.0
var _flash: float = 1.0
var _spin: float = 0.0


static func create(look: EmberBeamLook) -> EmberBeamFormFx:
	var fx := EmberBeamFormFx.new()
	fx.name = "FormFx"
	fx._look = look
	fx._cone = Polygon2D.new()
	fx._cone.name = "TorchCone"
	var cone_material := ShaderMaterial.new()
	cone_material.shader = TORCH_SHADER
	fx._cone.material = cone_material
	fx._cone.texture = StartSpellFx.white_texture()
	fx._cone.visible = false
	fx.add_child(fx._cone)
	fx.material = FireballEffectView.additive_material()
	return fx


## Zeigt die Form des Bilds: `origin` ist der Anfang des Hauptstrahls (Stab bzw. Mitte der Figur),
## `main_end` sein Ende; `edge_colors` die Farben der Nebenstrahlen des Prismas; `flash` der
## Faktor von „Blitzen verringern“. `picture` `null` oder `is_on` falsch: nichts.
func show_form(
	picture: EmberBeamPicture,
	is_on: bool,
	origin: Vector2,
	main_end: Vector2,
	heat: float,
	edge_colors: Array[Color],
	flash: float
) -> void:
	_is_on = is_on and picture != null
	_form = picture.form if _is_on else EmberBeamTalents.Form.NONE
	_flash = flash
	_show_cone(picture, origin, main_end, heat)
	_show_trails(picture)
	_prism_center = main_end
	_prism_edges = edge_colors
	queue_redraw()


## Lässt den Kristall des Prismas um `delta_s` Sekunden weiterdrehen.
func advance(delta_s: float) -> void:
	if _form != EmberBeamTalents.Form.PRISM:
		return
	_spin = fposmod(_spin + delta_s * _look.prism_spin_per_s * TAU, TAU)
	queue_redraw()


func is_cone_shown() -> bool:
	return _cone.visible


## Die Ecken des Kegels (erst die Düse, dann der Bogen am Ende).
func get_cone_polygon() -> PackedVector2Array:
	return _cone.polygon


func is_prism_shown() -> bool:
	return _form == EmberBeamTalents.Form.PRISM


## Wie viele Leuchtspuren gerade zu sehen sind.
func get_trail_count() -> int:
	return _trail_points.size()


func _show_cone(picture: EmberBeamPicture, origin: Vector2, main_end: Vector2, heat: float) -> void:
	_cone.visible = _form == EmberBeamTalents.Form.WELDING_TORCH and picture.cone_deg > 0.0
	if not _cone.visible:
		return
	var toward := main_end - origin
	var direction := 0.0 if toward.is_zero_approx() else toward.angle()
	var half := deg_to_rad(picture.cone_deg) / 2.0
	var points := PackedVector2Array([origin])
	var uvs := PackedVector2Array([Vector2(0.0, 0.5) * StartSpellFx.WHITE_TEXTURE_SIZE_PX])
	var count := _look.torch_arc_points
	for index in count:
		var share := float(index) / (count - 1)
		var angle := direction - half + share * half * 2.0
		points.append(origin + Vector2.from_angle(angle) * picture.range_px)
		uvs.append(Vector2(1.0, share) * StartSpellFx.WHITE_TEXTURE_SIZE_PX)
	_cone.polygon = points
	_cone.uv = uvs
	_cone.set_instance_shader_parameter(&"heat", heat)
	_cone.set_instance_shader_parameter(&"core_color", _look.torch_core_color)
	_cone.set_instance_shader_parameter(&"edge_color", _look.torch_edge_color)
	_cone.set_instance_shader_parameter(&"flow_per_s", _look.torch_flow_per_s)
	_cone.set_instance_shader_parameter(&"alpha", _look.torch_alpha * (0.6 + 0.4 * _flash))


## Hinter jedem kreisenden Strahl ein Fächer, der nach hinten verblasst (er dreht mit steigendem
## Winkel, die Spur liegt also bei kleineren Winkeln).
func _show_trails(picture: EmberBeamPicture) -> void:
	var is_beacon := _form == EmberBeamTalents.Form.BEACON and _look.beacon_trail_deg > 0.0
	_ring_radius = picture.range_px if is_beacon else 0.0
	_ring_center = picture.beacon_origin if is_beacon else Vector2.ZERO
	_trail_points.clear()
	_trail_colors.clear()
	if not is_beacon:
		return
	var span := deg_to_rad(_look.beacon_trail_deg)
	var count := _look.beacon_trail_points
	for index in mini(MAX_TRAILS, picture.beacon_angles.size()):
		var lead := picture.beacon_angles[index]
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		# Außen von hinten nach vorn, innen zurück: So verblasst die Spur je Winkel, auch nahe der Figur.
		for pass_index in 2:
			for step in count:
				var point_index := step if pass_index == 0 else count - 1 - step
				var share := float(point_index) / (count - 1)
				var radius := picture.range_px * (1.0 if pass_index == 0 else TRAIL_INNER_SHARE)
				var angle := lead - span + share * span
				points.append(picture.beacon_origin + Vector2.from_angle(angle) * radius)
				var color := _look.beacon_trail_color
				color.a *= share * _flash
				colors.append(color)
		_trail_points.append(points)
		_trail_colors.append(colors)


func _draw() -> void:
	# Je Stück ein Viereck (außen, innen): Ein Vieleck über die ganze Spur triangulierte quer und
	# mischte die Farben über die ganze Spur.
	var count := _look.beacon_trail_points
	for index in _trail_points.size():
		var points := _trail_points[index]
		var colors := _trail_colors[index]
		for step in count - 1:
			var inner := 2 * count - 1 - step
			draw_polygon(
				PackedVector2Array(
					[points[step], points[step + 1], points[inner - 1], points[inner]]
				),
				PackedColorArray([colors[step], colors[step + 1], colors[inner - 1], colors[inner]])
			)
	if _ring_radius > 0.0 and _look.beacon_ring_color.a > 0.0:
		var ring := _look.beacon_ring_color
		ring.a *= _flash
		draw_arc(_ring_center, _ring_radius, 0.0, TAU, 64, ring, _look.beacon_ring_width_px, true)
	if _form != EmberBeamTalents.Form.PRISM:
		return
	var glow := _look.prism_glow_color
	glow.a *= _flash
	StartSpellFx.draw_glow(self, _prism_center, _look.prism_size_px * 2.2, glow)
	var corners := PackedVector2Array()
	for index in 3:
		corners.append(
			_prism_center + Vector2.from_angle(_spin + TAU * index / 3.0) * _look.prism_size_px
		)
	draw_colored_polygon(corners, _look.prism_color)
	for index in 3:
		var color := (
			_prism_edges[index % _prism_edges.size()]
			if not _prism_edges.is_empty()
			else _look.hot_color
		)
		draw_line(corners[index], corners[(index + 1) % 3], color, 2.0, true)

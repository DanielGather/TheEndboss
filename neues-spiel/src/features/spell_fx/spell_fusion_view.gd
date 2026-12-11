class_name SpellFusionView
extends Node2D
## Die Optik zweier Verschmelzungen (PRD Karten, Builds und Entwicklungen 9.5), im Dungeon als Kind
## der Ansicht ihres Start-Zaubers (`on`). Sonnenkorona (`show_rays`): kurze Glutstrahlen mit dem
## Shader des Glutstrahls schießen von der Figur zu jedem Getroffenen, die Figur glüht kurz auf, am
## Ziel stieben Funken. Feuerdrachen (`show_drakes`): Bei jedem Einschlag läuft ein Glutring bis an
## den Rand der Fläche, ein Feuergeist bricht mit Funken aus dem Krater, steigt mit Schweif im
## Bogen auf und zerstiebt. Beides kurz, mit Licht aus einem kleinen Vorrat; „Blitzen verringern“
## dämpft Licht und Glühen. Andere Elemente als Feuer färben in ihrer Zustandsfarbe. Werte aus dem
## `SpellFusionLook`. Nur Anzeige: Wen die Verschmelzung trifft, steht schon fest.

const BEAM_SHADER: Shader = preload("res://src/features/spell_fx/ember_beam.gdshader")
const NODE_NAME: String = "SpellFusionView"
## Ecken des Flammenkörpers (reine Zeichen-Auflösung).
const BODY_POINT_COUNT: int = 12

static var _line_texture: GradientTexture2D = null

var _look: SpellFusionLook = null
var _rays: Array[Ray] = []
var _drakes: Array[Drake] = []
var _ray_lines: Array[Line2D] = []
var _lights: Array[PointLight2D] = []
var _light_ages_ms: PackedFloat32Array = PackedFloat32Array()
var _sparks: FxSparks = null
var _layer: Node2D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _sun_center: Vector2 = Vector2.ZERO
var _sun_age_ms: float = -1.0
## Strahl außen, Strahl heiß, Geist, Inneres, Glühen, Ring: in der Farbe des Elements.
var _colors: Array[Color] = []


## Ein Strahl der Sonnenkorona.
class Ray:
	extends RefCounted
	var from: Vector2
	var to: Vector2
	var age_ms: float = 0.0


## Ein Feuergeist mit seinem Glutring.
class Drake:
	extends RefCounted
	var point: Vector2
	var radius: float
	var side: float = 1.0
	var age_ms: float = 0.0


static func create(look: SpellFusionLook) -> SpellFusionView:
	var view := SpellFusionView.new()
	view.name = NODE_NAME
	view._look = look
	view._rng.randomize()
	view._sparks = FxSparks.create(look.max_sparks)
	view._sparks.drag_per_s = 2.0
	view._sparks.rise_px_per_s2 = -200.0
	view._layer = Node2D.new()
	view._layer.name = "Glow"
	view._layer.material = FireballEffectView.additive_material()
	view._layer.draw.connect(view._draw_layer)
	view.add_child(view._layer)
	for _index in look.max_rays * 2:
		view._ray_lines.append(view._build_line())
	for _index in look.max_lights:
		var light := StartSpellFx.build_light(look.light_radius_px, look.ray_hot_color)
		view.add_child(light)
		view._lights.append(light)
		view._light_ages_ms.append(-1.0)
	view._tint(Element.Kind.FIRE)
	return view


## Die Ansicht unter `parent` (die des Start-Zaubers), beim ersten Mal mit dem Look von `fusion`
## angelegt. So verschwindet sie mit ihr, wenn der Start-Zauber wechselt.
static func on(parent: Node, fusion: SpellFusionEffect) -> SpellFusionView:
	var view := parent.get_node_or_null(NODE_NAME) as SpellFusionView
	if view != null:
		return view
	view = create(fusion.get_look())
	parent.add_child(view)
	return view


## Sonnenkorona: Strahlen von `origin` (Mitte der Figur) zu jedem Punkt in `targets`, höchstens
## `max_rays` zugleich; leer zeigt nichts.
func show_rays(origin: Vector2, targets: PackedVector2Array, element: Element.Kind) -> void:
	if targets.is_empty():
		return
	_tint(element)
	_sun_center = origin
	_sun_age_ms = 0.0
	_light_up(origin)
	for target in targets:
		if _rays.size() >= _look.max_rays:
			_rays.pop_front()
		var ray := Ray.new()
		var direction := (target - origin).normalized()
		ray.from = origin + direction * minf(_look.ray_start_px, origin.distance_to(target))
		ray.to = target
		_rays.append(ray)
		_burst_sparks(target, _look.ray_spark_count, _colors[1])
	_update_rays()


## Feuerdrachen: je Einschlag in `impacts` ein Glutring bis `radius_px` und ein aufsteigender
## Feuergeist, höchstens `max_drakes` zugleich.
func show_drakes(impacts: Array[Vector2], radius_px: float, element: Element.Kind) -> void:
	if impacts.is_empty():
		return
	_tint(element)
	for impact in impacts:
		if _drakes.size() >= _look.max_drakes:
			_drakes.pop_front()
		var drake := Drake.new()
		drake.point = impact
		drake.radius = radius_px
		drake.side = 1.0 if _rng.randf() < 0.5 else -1.0
		_drakes.append(drake)
		_light_up(impact)
		_burst_sparks(impact, _look.drake_spark_count, _colors[3])


func get_ray_count() -> int:
	return _rays.size()


func get_ray_end(index: int) -> Vector2:
	return _rays[index].to


## So weit ist der Strahl `index` gerade gewachsen, 0 bis 1.
func get_ray_reach(index: int) -> float:
	return _reach_of(_rays[index])


func get_drake_count() -> int:
	return _drakes.size()


## Wo der Feuergeist `index` gerade ist.
func get_drake_position(index: int) -> Vector2:
	return _drake_position(_drakes[index], _drakes[index].age_ms / _look.drake_ms)


## Radius des Glutrings um den Einschlag des Geists `index`.
func get_ring_radius(index: int) -> float:
	return _ring_radius(_drakes[index])


func get_lit_lights() -> Array[PointLight2D]:
	var lit: Array[PointLight2D] = []
	for light in _lights:
		if light.enabled:
			lit.append(light)
	return lit


func get_spark_count() -> int:
	return _sparks.get_count()


func advance(delta_s: float) -> void:
	var delta_ms := delta_s * 1000.0
	_sparks.advance(delta_ms)
	var shining: Array[Ray] = []
	for ray in _rays:
		ray.age_ms += delta_ms
		if ray.age_ms < _look.ray_ms:
			shining.append(ray)
	_rays = shining
	var rising: Array[Drake] = []
	for drake in _drakes:
		drake.age_ms += delta_ms
		if drake.age_ms < _look.drake_ms:
			rising.append(drake)
			continue
		var top := _drake_position(drake, 1.0)
		_burst_sparks(top, _look.drake_spark_count, _colors[2])
	_drakes = rising
	if _sun_age_ms >= 0.0:
		_sun_age_ms += delta_ms
		if _sun_age_ms >= _look.ray_ms:
			_sun_age_ms = -1.0
	_advance_lights(delta_ms)
	_update_rays()
	_layer.queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _build_line() -> Line2D:
	var line := Line2D.new()
	line.texture = _get_line_texture()
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var shader_material := ShaderMaterial.new()
	shader_material.shader = BEAM_SHADER
	line.material = shader_material
	line.visible = false
	add_child(line)
	return line


## Je Strahl ein Glühen und ein Kern mit dem Shader des Glutstrahls; sie wachsen bis zum Ziel und
## verblassen.
func _update_rays() -> void:
	var flash := _get_flash_factor()
	for index in _ray_lines.size():
		var line := _ray_lines[index]
		var ray_index := index / 2
		line.visible = ray_index < _rays.size()
		if not line.visible:
			continue
		var ray := _rays[ray_index]
		var is_glow := index % 2 == 0
		var fade := 1.0 - ray.age_ms / _look.ray_ms
		var end := ray.from.lerp(ray.to, _reach_of(ray))
		line.points = PackedVector2Array([ray.from, end])
		line.width = (_look.ray_glow_width_px if is_glow else _look.ray_core_width_px) * fade
		var outer := _colors[0]
		var hot := _colors[1]
		var strength := fade * (flash if is_glow else 1.0)
		line.set_instance_shader_parameter(&"length_px", ray.from.distance_to(end))
		line.set_instance_shader_parameter(&"heat", 1.0 - fade)
		line.set_instance_shader_parameter(&"cold_color", Color(outer, outer.a * strength))
		line.set_instance_shader_parameter(&"hot_color", Color(hot, hot.a * strength))
		line.set_instance_shader_parameter(&"white_core", 0.0 if is_glow else 1.0)


func _reach_of(ray: Ray) -> float:
	if _look.ray_grow_share <= 0.0:
		return 1.0
	return clampf(ray.age_ms / (_look.ray_ms * _look.ray_grow_share), 0.0, 1.0)


## Der Bogen des Geists: aus dem Krater schnell hoch, zur Seite ausschwingend, oben langsamer.
func _drake_position(drake: Drake, share: float) -> Vector2:
	var t := clampf(share, 0.0, 1.0)
	var rise := 1.0 - pow(1.0 - t, 2.0)
	var swing := sin(t * PI) * drake.side * _look.drake_swing_px
	return drake.point + Vector2(swing, -rise * _look.drake_rise_px)


func _ring_radius(drake: Drake) -> float:
	var share := clampf(drake.age_ms / _look.ring_ms, 0.0, 1.0)
	return drake.radius * (1.0 - pow(1.0 - share, 3.0))


func _draw_layer() -> void:
	var flash := _get_flash_factor()
	if _sun_age_ms >= 0.0:
		var sun := _colors[4]
		sun.a *= (1.0 - _sun_age_ms / _look.ray_ms) * flash
		StartSpellFx.draw_glow(_layer, _sun_center, _look.sun_radius_px, sun)
	for drake in _drakes:
		_draw_ring(drake, flash)
		_draw_drake(drake, flash)
	_sparks.draw(_layer)


func _draw_ring(drake: Drake, flash: float) -> void:
	var share := drake.age_ms / _look.ring_ms
	if share >= 1.0:
		return
	var color := _colors[5]
	color.a *= 1.0 - share
	var radius := _ring_radius(drake)
	_layer.draw_arc(drake.point, radius, 0.0, TAU, 48, color, _look.ring_width_px, true)
	StartSpellFx.draw_glow(_layer, drake.point, radius, Color(color, color.a * 0.35 * flash))


## Schweif, Glühen und Flammenkörper des Geists; er schrumpft im letzten Viertel.
func _draw_drake(drake: Drake, flash: float) -> void:
	var share := drake.age_ms / _look.drake_ms
	var at := _drake_position(drake, share)
	var size := _look.drake_body_radius_px * clampf((1.0 - share) * 4.0, 0.0, 1.0)
	var glow := _colors[4]
	var points := _look.drake_tail_points
	for step in range(1, points):
		var back := share - 0.35 * float(step) / points
		var front := share - 0.35 * float(step - 1) / points
		if back < 0.0:
			break
		var fade := 1.0 - float(step) / points
		_layer.draw_line(
			_drake_position(drake, front),
			_drake_position(drake, back),
			Color(glow, glow.a * fade),
			_look.drake_tail_width_px * fade * (size / _look.drake_body_radius_px),
			true
		)
	StartSpellFx.draw_glow(_layer, at, _look.drake_glow_radius_px, Color(glow, glow.a * flash))
	if size <= 0.5:
		return
	var sway := sin(share * TAU * 3.0) * 0.3 * drake.side
	var tip := at + Vector2(sway * size * 2.0, -size * (1.0 + _look.drake_flame_share))
	var outline := PackedVector2Array([tip])
	for step in BODY_POINT_COUNT + 1:
		var angle := -PI / 2.0 + 0.7 + (TAU - 1.4) * step / BODY_POINT_COUNT
		outline.append(at + Vector2.from_angle(angle) * size)
	_layer.draw_colored_polygon(outline, _colors[2])
	var core := PackedVector2Array()
	for point in outline:
		core.append(at + (point - at) * 0.55 + Vector2(0.0, size * 0.2))
	_layer.draw_colored_polygon(core, _colors[3])


func _burst_sparks(at: Vector2, count: int, color: Color) -> void:
	for _spark in count:
		var direction := Vector2.from_angle(_rng.randf() * TAU)
		var speed := _look.spark_speed_px_per_s * _rng.randf_range(0.5, 1.0)
		_sparks.emit(at, direction * speed, _look.spark_life_ms, color, _look.spark_width_px)


## Ein freies Licht aus dem Vorrat bei `at`; ist keins frei, das älteste.
func _light_up(at: Vector2) -> void:
	var energy := _look.light_energy * _get_flash_factor()
	if _lights.is_empty() or energy <= 0.0:
		return
	var chosen := 0
	for index in _lights.size():
		if _light_ages_ms[index] < 0.0:
			chosen = index
			break
		if _light_ages_ms[index] > _light_ages_ms[chosen]:
			chosen = index
	var light := _lights[chosen]
	light.position = at
	light.color = _colors[1]
	light.energy = energy
	light.enabled = true
	_light_ages_ms[chosen] = 0.0


## Lichter verlöschen über die längere der beiden Dauern.
func _advance_lights(delta_ms: float) -> void:
	var life_ms := maxf(_look.ray_ms, _look.drake_ms)
	var energy := _look.light_energy * _get_flash_factor()
	for index in _lights.size():
		if _light_ages_ms[index] < 0.0:
			continue
		_light_ages_ms[index] += delta_ms
		var light := _lights[index]
		if _light_ages_ms[index] >= life_ms:
			_light_ages_ms[index] = -1.0
			light.enabled = false
			continue
		light.energy = energy * (1.0 - _light_ages_ms[index] / life_ms)


## Feuer (und ohne Element): die Farben des Looks; sonst die Zustandsfarbe des Elements.
func _tint(element: Element.Kind) -> void:
	_colors = [
		_look.ray_color,
		_look.ray_hot_color,
		_look.drake_body_color,
		_look.drake_core_color,
		_look.drake_glow_color,
		_look.ring_color,
	]
	if element == Element.Kind.FIRE or element == Element.Kind.NONE:
		return
	var content := GameState.game_content
	var config := content.element_config if content != null else null
	var element_def := config.get_element(element) if config != null else null
	if element_def == null or element_def.look == null:
		return
	var tone := element_def.look.condition_color
	var light := element_def.look.condition_highlight_color
	for index: int in [0, 2, 4, 5]:
		_colors[index] = Color(tone, _colors[index].a)
	for index: int in [1, 3]:
		_colors[index] = Color(light, _colors[index].a)


func _get_flash_factor() -> float:
	var content := GameState.game_content
	return ElementFireballLooks.get_flash_factor(
		content.element_config if content != null else null
	)


## Eine weiße Textur, damit `Line2D` UV längs und quer erzeugt (die Farbe macht der Shader).
static func _get_line_texture() -> GradientTexture2D:
	if _line_texture != null:
		return _line_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color.WHITE)
	_line_texture = GradientTexture2D.new()
	_line_texture.gradient = gradient
	_line_texture.width = 4
	_line_texture.height = 4
	return _line_texture

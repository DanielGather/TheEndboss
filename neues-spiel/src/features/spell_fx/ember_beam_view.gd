class_name EmberBeamView
extends Node2D
## Die Optik und die Töne des Glutstrahls (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), im
## Dungeon (`DungeonSpellcaster`) und im Boss-Kampf (`PlayerSpellcaster`): von der Stabspitze zum
## Ende des Strahls ein Kern und ein Glühen mit fließender Glut (Shader `ember_beam.gdshader`), die
## mit dem Aufheizen von Orange zu Weiß werden, breiter werden und stärker flimmern; darum
## Hitzeflimmern (das Bild dahinter wabert), Funkenregen am Trefferpunkt und Lichter entlang des
## Strahls. Nebenstrahlen der Rune Streulicht vom Ziel aus sind dünner. Ein Ton beim Anbrennen und
## einer, wenn er voll aufgeheizt ist. „Blitzen verringern“ dämpft Flimmern und Licht. Werte aus dem
## Look der `EmberBeamConfig`. Nur Anzeige: Wen der Strahl trifft, steht schon fest.

## Wie viele Nebenstrahlen höchstens gezeigt werden (die Rune Streulicht trifft weniger).
const MAX_SPLIT_BEAMS: int = 4
const BEAM_SHADER: Shader = preload("res://src/features/spell_fx/ember_beam.gdshader")
const HAZE_SHADER: Shader = preload("res://src/features/spell_fx/ember_beam_haze.gdshader")

static var _line_texture: GradientTexture2D = null

var _look: EmberBeamLook = null
var _origin: Vector2 = Vector2.ZERO
## Wo die Strahlen enden: erst das Ende des Hauptstrahls, dann die Nebenziele; leer = aus.
var _ends: PackedVector2Array = PackedVector2Array()
var _heat_fraction: float = 0.0
var _haze: Line2D = null
var _glow: Line2D = null
var _core: Line2D = null
var _split_glows: Array[Line2D] = []
var _split_cores: Array[Line2D] = []
var _lights: Array[PointLight2D] = []
var _sparks: FxSparks = null
var _spark_layer: Node2D = null
var _spark_debt: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(config: EmberBeamConfig) -> EmberBeamView:
	var view := EmberBeamView.new()
	view.name = "EmberBeamView"
	view._look = config.look if config.look != null else EmberBeamLook.new()
	view._build()
	return view


## Im Boss-Kampf: über dem Körper des Bosses, der erst nach dem Zaubernden in die Welt kommt.
func put_above_targets() -> void:
	z_index = _look.arena_z_index


## Zeigt den Strahl von `origin` zu `ends` (leer: aus) mit dieser Hitze (0 bis 1).
func show_beam(origin: Vector2, ends: PackedVector2Array, heat_fraction: float) -> void:
	if _ends.is_empty() and ends.is_empty():
		return
	var was_showing := not _ends.is_empty()
	var was_white_hot := _heat_fraction >= 1.0
	_origin = origin
	_ends = ends
	_heat_fraction = clampf(heat_fraction, 0.0, 1.0)
	if not was_showing and is_showing():
		AudioService.play(SoundEvent.Id.EMBER_BEAM_IGNITE)
	if is_showing() and not was_white_hot and _heat_fraction >= 1.0:
		AudioService.play(SoundEvent.Id.EMBER_BEAM_WHITE_HOT)
	_update_lines()
	_update_lights()


## Ist der Strahl gerade zu sehen?
func is_showing() -> bool:
	return not _ends.is_empty()


## Breite des Kerns des Hauptstrahls in diesem Bild (wächst mit der Hitze).
func get_core_width() -> float:
	return _core.width


## Die Farbe des Strahls bei der jetzigen Hitze (kalt bis heiß gemischt).
func get_beam_color() -> Color:
	return _look.cold_color.lerp(_look.hot_color, _heat_fraction)


## Wie viele Nebenstrahlen gerade zu sehen sind.
func get_split_count() -> int:
	var count := 0
	for line in _split_cores:
		if line.visible:
			count += 1
	return count


## Die Lichter, die gerade leuchten.
func get_lit_lights() -> Array[PointLight2D]:
	var lit: Array[PointLight2D] = []
	for light in _lights:
		if light.enabled:
			lit.append(light)
	return lit


func get_spark_count() -> int:
	return _sparks.get_count()


## Lässt die Funken um `delta_s` Sekunden altern; brennt der Strahl, sprühen neue am Ziel.
func advance(delta_s: float) -> void:
	var delta_ms := delta_s * 1000.0
	if is_showing():
		var per_s := _look.sparks_per_s * (0.5 + 0.5 * _heat_fraction)
		_spark_debt += per_s * delta_s
		while _spark_debt >= 1.0:
			_spark_debt -= 1.0
			_emit_spark(_ends[0])
	else:
		_spark_debt = 0.0
	if _sparks.get_count() > 0 or is_showing():
		_sparks.advance(delta_ms)
		_spark_layer.queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _build() -> void:
	_rng.randomize()
	_sparks = FxSparks.create(_look.max_sparks)
	_sparks.drag_per_s = 2.5
	_sparks.rise_px_per_s2 = -260.0
	_haze = _build_line(HAZE_SHADER)
	_glow = _build_line(BEAM_SHADER)
	_core = _build_line(BEAM_SHADER)
	_glow.set_instance_shader_parameter(&"white_core", 0.0)
	for _index in MAX_SPLIT_BEAMS:
		var split_glow := _build_line(BEAM_SHADER)
		split_glow.set_instance_shader_parameter(&"white_core", 0.0)
		_split_glows.append(split_glow)
		_split_cores.append(_build_line(BEAM_SHADER))
	_spark_layer = Node2D.new()
	_spark_layer.name = "Sparks"
	_spark_layer.material = FireballEffectView.additive_material()
	_spark_layer.draw.connect(func() -> void: _sparks.draw(_spark_layer))
	add_child(_spark_layer)
	for _index in _look.light_count:
		var light := StartSpellFx.build_light(_look.light_radius_px, _look.hot_color)
		add_child(light)
		_lights.append(light)


func _build_line(shader: Shader) -> Line2D:
	var line := Line2D.new()
	line.texture = _get_line_texture()
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	line.material = shader_material
	line.visible = false
	add_child(line)
	return line


func _update_lines() -> void:
	var showing := is_showing()
	var widen := 1.0 + _look.heat_widen_share * _heat_fraction
	var flicker := _look.flicker_amount * _get_flash_factor()
	var haze_px := _look.haze_distortion_px * _heat_fraction
	_haze.visible = showing and haze_px > 0.0
	_place_line(_haze, _origin, _ends[0] if showing else _origin, _look.haze_width_px * widen)
	_haze.set_instance_shader_parameter(&"distortion_px", haze_px)
	for pair: Array in [[_glow, _look.glow_width_px], [_core, _look.core_width_px]]:
		var line: Line2D = pair[0]
		var base_width: float = pair[1]
		line.visible = showing
		if showing:
			_place_line(line, _origin, _ends[0], base_width * widen)
			_tint_line(line, line == _glow, flicker)
	for index in MAX_SPLIT_BEAMS:
		var is_split_shown := showing and index + 1 < _ends.size()
		_split_glows[index].visible = is_split_shown
		_split_cores[index].visible = is_split_shown
		if not is_split_shown:
			continue
		var share := _look.split_width_share * widen
		_place_line(_split_glows[index], _ends[0], _ends[index + 1], _look.glow_width_px * share)
		_place_line(_split_cores[index], _ends[0], _ends[index + 1], _look.core_width_px * share)
		_tint_line(_split_glows[index], true, flicker)
		_tint_line(_split_cores[index], false, flicker)


func _place_line(line: Line2D, from: Vector2, to: Vector2, width: float) -> void:
	line.points = PackedVector2Array([from, to])
	line.width = width
	line.set_instance_shader_parameter(&"length_px", from.distance_to(to))


func _tint_line(line: Line2D, is_glow: bool, flicker: float) -> void:
	line.set_instance_shader_parameter(&"heat", _heat_fraction)
	line.set_instance_shader_parameter(
		&"cold_color", _look.glow_cold_color if is_glow else _look.cold_color
	)
	line.set_instance_shader_parameter(
		&"hot_color", _look.glow_hot_color if is_glow else _look.hot_color
	)
	line.set_instance_shader_parameter(&"flow_per_s", _look.flow_per_s)
	line.set_instance_shader_parameter(&"wavelength_px", _look.flow_wavelength_px)
	line.set_instance_shader_parameter(&"flicker", flicker)
	line.set_instance_shader_parameter(&"flicker_per_s", _look.flicker_per_s)


## Die Lichter liegen gleichmäßig auf dem Hauptstrahl; ihre Stärke folgt der Hitze.
func _update_lights() -> void:
	var count := _lights.size()
	var energy := _look.light_energy * (0.5 + 0.5 * _heat_fraction) * _get_flash_factor()
	for index in count:
		var light := _lights[index]
		light.enabled = is_showing() and energy > 0.0
		if not light.enabled:
			continue
		light.position = _origin.lerp(_ends[0], float(index + 1) / (count + 1))
		light.energy = energy
		light.color = get_beam_color()


func _emit_spark(at: Vector2) -> void:
	var away := (at - _origin).normalized()
	var angle := away.angle() + PI + _rng.randf_range(-1.3, 1.3)
	var speed := _look.spark_speed_px_per_s * _rng.randf_range(0.5, 1.0)
	_sparks.emit(
		at,
		Vector2.from_angle(angle) * speed,
		_look.spark_life_ms * _rng.randf_range(0.6, 1.0),
		_look.spark_color,
		_look.spark_width_px
	)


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

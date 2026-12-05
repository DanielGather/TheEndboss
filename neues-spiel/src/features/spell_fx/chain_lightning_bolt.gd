class_name ChainLightningBolt
extends Node2D
## Ein Blitz des Kettenblitzes (PRD Kettenblitz/Pulsschlag 7), vorgebaut im Pool
## (`ChainLightningFx`) und immer wieder verwendet: je Glied der Kette eine gezackte `Line2D` mit
## Shader (Kern und Halo getrennt, Flackern), die Glieder erscheinen nacheinander (`link_delay_ms`)
## und verblassen; in den ersten `jitter_ms` jedes Glieds werden die Zacken neu gewürfelt (mit
## „Blitzen verringern“ seltener). Am Einschlag fliegen Funken (`_draw`, additiv), am Boden glimmt
## es nach (`draw_ground`), ein kritischer Einschlag leuchtet kurz (`PointLight2D`). Läuft über
## sein eigenes Alter und ist danach unsichtbar und frei. Werte aus dem `ChainLightningLook`.

## Ein additives Material für die Funken aller Blitze.
static var _shared_material: CanvasItemMaterial = null
## Der Shader der Glieder (je Glied eigene Werte als `instance uniform`).
static var _line_material: ShaderMaterial = null

var _look: ChainLightningLook = null
var _links: Array[Link] = []
var _lines: Array[Line2D] = []
var _age_ms: float = -1.0
var _flash_factor: float = 1.0
## So viele Millisekunden liegen mindestens zwischen zwei neuen Zacken (0 = jedes Bild).
var _reroll_interval_ms: float = 0.0
var _since_reroll_ms: float = 0.0
var _core_color: Color = Color.WHITE
var _halo_color: Color = Color.WHITE
## Je Glied die Richtungen seiner Funken (Einheitsvektoren), hintereinander.
var _spark_directions: PackedVector2Array = PackedVector2Array()
var _light: PointLight2D = null
var _has_light: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Ein Glied der Kette: von wo nach wo, ob dort etwas getroffen wurde (Funken, Nachleuchten) und ob
## kritisch (Licht).
class Link:
	var from: Vector2
	var to: Vector2
	var has_impact: bool
	var is_crit: bool

	static func create(start: Vector2, end: Vector2, impact: bool, crit: bool) -> Link:
		var link := Link.new()
		link.from = start
		link.to = end
		link.has_impact = impact
		link.is_crit = crit
		return link


static func create(look: ChainLightningLook) -> ChainLightningBolt:
	var bolt := ChainLightningBolt.new()
	bolt._look = look
	bolt.visible = false
	if _shared_material == null:
		_shared_material = FireballEffectView.additive_material()
	bolt.material = _shared_material
	bolt._rng.randomize()
	if look.crit_light_energy > 0.0:
		bolt._light = StartSpellFx.build_light(look.light_radius_px, look.core_color)
		bolt.add_child(bolt._light)
	return bolt


## Spielt diese Kette in diesen Farben. `flash_factor` dämpft Licht, Funkenblitz und Flackern
## („Blitzen verringern“), `reroll_interval_ms` begrenzt, wie oft die Zacken neu gewürfelt werden;
## `flicker_rate` ist das Flackern je Sekunde; `with_light`: Ein Krit darf leuchten.
func play(
	links: Array[Link],
	core: Color,
	halo: Color,
	flash_factor: float,
	reroll_interval_ms: float,
	flicker_rate: float,
	with_light: bool
) -> void:
	_links = links
	_core_color = core
	_halo_color = halo
	_flash_factor = flash_factor
	_reroll_interval_ms = reroll_interval_ms
	_since_reroll_ms = 0.0
	_age_ms = 0.0
	visible = true
	_ensure_lines(links.size())
	_spark_directions.clear()
	for index in _lines.size():
		var line := _lines[index]
		line.visible = false
		if index >= links.size():
			continue
		line.points = jag(links[index].from, links[index].to, _look, _rng)
		line.set_instance_shader_parameter(&"core_color", core)
		line.set_instance_shader_parameter(&"halo_color", halo)
		line.set_instance_shader_parameter(&"core_share", _look.core_width_share)
		line.set_instance_shader_parameter(&"flicker_amount", _look.flicker_amount * flash_factor)
		line.set_instance_shader_parameter(&"flicker_rate", flicker_rate)
		line.set_instance_shader_parameter(&"seed", _rng.randf())
		for spark in _look.spark_count:
			_spark_directions.append(Vector2.from_angle(_rng.randf() * TAU))
	_place_light(with_light)
	advance(0.0)


func is_active() -> bool:
	return _age_ms >= 0.0


func has_light() -> bool:
	return is_active() and _has_light and _age_ms < _get_light_start_ms() + _look.light_duration_ms


func get_link_count() -> int:
	return _links.size()


func get_link(index: int) -> Link:
	return _links[index]


## Die Punkte der gezackten Linie dieses Glieds gerade.
func get_link_points(index: int) -> PackedVector2Array:
	return _lines[index].points


## Ist dieses Glied gerade zu sehen (erschienen und noch nicht verblasst)?
func is_link_visible(index: int) -> bool:
	return _lines[index].visible


func get_core_color() -> Color:
	return _core_color


func get_halo_color() -> Color:
	return _halo_color


## Die Stärke des Lichts jetzt (0 ohne Licht).
func get_light_energy() -> float:
	if not has_light():
		return 0.0
	var share := clampf((_age_ms - _get_light_start_ms()) / _look.light_duration_ms, 0.0, 1.0)
	return _look.crit_light_energy * _flash_factor * (1.0 - share)


## Wie lange der Blitz samt Funken und Nachleuchten läuft, in Millisekunden.
func get_total_ms() -> float:
	var last_start := maxf(0.0, (_links.size() - 1) * _look.link_delay_ms)
	return (
		last_start
		+ maxf(_look.link_duration_ms, maxf(_look.spark_duration_ms, _look.afterglow_duration_ms))
	)


## Ein Bild: Glieder erscheinen nacheinander und verblassen, Zacken neu, Licht klingt ab.
func advance(delta_ms: float) -> void:
	if not is_active():
		return
	_age_ms += delta_ms
	if _age_ms >= get_total_ms():
		_finish()
		return
	_since_reroll_ms += delta_ms
	var rerolls := _since_reroll_ms >= _reroll_interval_ms
	if rerolls:
		_since_reroll_ms = 0.0
	for index in _links.size():
		var line := _lines[index]
		var link_age := get_link_age_ms(_age_ms, index, _look.link_delay_ms)
		line.visible = link_age >= 0.0 and link_age < _look.link_duration_ms
		if not line.visible:
			continue
		var fade := 1.0 - pow(link_age / _look.link_duration_ms, 2.0)
		line.default_color = Color(1.0, 1.0, 1.0, fade)
		if rerolls and delta_ms > 0.0 and link_age < _look.jitter_ms:
			line.points = jag(_links[index].from, _links[index].to, _look, _rng)
	if _light != null:
		_light.enabled = has_light()
		_light.energy = get_light_energy()
	queue_redraw()


## Das Nachleuchten am Boden unter jedem Einschlag (auf `canvas`, der Ebene des Bodens).
func draw_ground(canvas: CanvasItem) -> void:
	if not is_active():
		return
	for index in _links.size():
		var link := _links[index]
		var link_age := get_link_age_ms(_age_ms, index, _look.link_delay_ms)
		if not link.has_impact or link_age < 0.0 or link_age >= _look.afterglow_duration_ms:
			continue
		var share := link_age / _look.afterglow_duration_ms
		var glow := _halo_color
		glow.a = _look.afterglow_alpha * pow(1.0 - share, 1.5)
		StartSpellFx.draw_glow(canvas, link.to, _look.afterglow_radius_px, glow)


## Wie alt ein Glied ist: das Alter des Blitzes minus sein Versatz (negativ: noch nicht erschienen).
static func get_link_age_ms(bolt_age_ms: float, link_index: int, link_delay_ms: float) -> float:
	return bolt_age_ms - link_index * link_delay_ms


## Eine gezackte Linie von `from` nach `to`: Knicke im Abstand `jag_spacing_px`, seitlich höchstens
## `jag_amplitude_px` (zur Mitte hin am weitesten, die Enden liegen genau).
static func jag(
	from: Vector2, to: Vector2, look: ChainLightningLook, rng: RandomNumberGenerator
) -> PackedVector2Array:
	var steps := maxi(1, ceili(from.distance_to(to) / look.jag_spacing_px))
	var across := (to - from).orthogonal().normalized()
	var points := PackedVector2Array()
	for index in steps + 1:
		var along := float(index) / steps
		var sway := 0.0
		if index > 0 and index < steps:
			sway = rng.randf_range(-1.0, 1.0) * look.jag_amplitude_px * sin(PI * along)
		points.append(from.lerp(to, along) + across * sway)
	return points


func _draw() -> void:
	if not is_active():
		return
	var spark_index := 0
	for index in _links.size():
		var link := _links[index]
		var link_age := get_link_age_ms(_age_ms, index, _look.link_delay_ms)
		var first_spark := spark_index
		spark_index += _look.spark_count
		if not link.has_impact or link_age < 0.0 or link_age >= _look.spark_duration_ms:
			continue
		var progress := link_age / _look.spark_duration_ms
		var flash := _core_color
		flash.a = (1.0 - progress) * _flash_factor
		StartSpellFx.draw_glow(self, link.to, _look.afterglow_radius_px * 0.7, flash)
		var sparks := PackedVector2Array()
		var reach := ease(progress, 0.4) * _look.spark_length_px
		for spark in _look.spark_count:
			var direction := _spark_directions[first_spark + spark]
			sparks.append(link.to + direction * reach * 0.4)
			sparks.append(link.to + direction * reach)
		var spark_color := _core_color.lerp(_halo_color, progress)
		spark_color.a = 1.0 - progress
		draw_multiline(sparks, spark_color, 1.5)


func _ensure_lines(count: int) -> void:
	if _line_material == null:
		_line_material = ShaderMaterial.new()
		_line_material.shader = load("res://src/features/spell_fx/chain_lightning_bolt.gdshader")
	while _lines.size() < count:
		var line := Line2D.new()
		line.width = _look.halo_width_px
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.material = _line_material
		line.visible = false
		add_child(line)
		_lines.append(line)


## Das Licht sitzt am ersten kritischen Einschlag (ohne Krit oder ohne Erlaubnis aus).
func _place_light(with_light: bool) -> void:
	_has_light = false
	if _light == null:
		return
	for link in _links:
		if with_light and link.is_crit and link.has_impact:
			_light.position = link.to
			_light.color = _core_color
			_has_light = true
			break
	_light.enabled = _has_light


## Das Licht leuchtet ab dem Erscheinen des ersten kritischen Glieds.
func _get_light_start_ms() -> float:
	for index in _links.size():
		if _links[index].is_crit and _links[index].has_impact:
			return index * _look.link_delay_ms
	return 0.0


func _finish() -> void:
	_age_ms = -1.0
	visible = false
	_has_light = false
	if _light != null:
		_light.enabled = false
	for line in _lines:
		line.visible = false

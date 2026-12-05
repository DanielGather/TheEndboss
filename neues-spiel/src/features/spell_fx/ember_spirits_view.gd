class_name EmberSpiritsView
extends Node2D
## Die Optik und die Töne der Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), im
## Dungeon (`DungeonSpellcaster`) und im Boss-Kampf (`PlayerSpellcaster`): kleine Flammengestalten
## mit Gesicht und Schweif, die um die Figur schweben und wippen. Kurz vor dem Angriffstakt nehmen
## sie Anlauf (ziehen sich zur Figur zurück und glühen auf), dann stürzt sich jeder, der stößt, auf
## sein Ziel und kehrt zurück. Ein erlöschender Geist stiebt als Funken nach oben auseinander, ein
## neuer bildet sich aus Funken, die zusammenfliegen; die Explosion der Rune Opferglut ist ein
## Glutring mit Funken und kurzem Licht. Töne: ein Stoß je Angriffstakt, eine Neubildung, eine
## Explosion. „Blitzen verringern“ dämpft Flackern und Licht. Werte aus dem Look der
## `EmberSpiritsConfig`. Nur Anzeige: Wen die Geister treffen, steht schon fest.
##
## Formen der Talente (PRD Talentbäume der Zauber 8, Etappe 13b; nur im Dungeon mit
## `EmberSpiritsPicture`): Der Koloss ist ein großer Geist, die Geister des Geisterschwarms sind
## kleiner und nebelviolett und stieben beim Erlöschen auseinander; Stampfringe, Glutkugeln und
## Irrlichter zeichnet das Kind `EmberSpiritsFormFx`.

## Ecken des Flammenkörpers (reine Zeichen-Auflösung).
const BODY_POINT_COUNT: int = 12

## Ohne Töne (die Vorschau im Talente-Screen).
var is_muted: bool = false

var _look: EmberSpiritsLook = null
var _center: Vector2 = Vector2.ZERO
var _time_s: float = 0.0
## Je Geist: lebt er (im letzten Bild), wo er gezeichnet ist, sein Schweif, Sturz und Neubildung.
var _was_alive: Array[bool] = []
var _drawn: PackedVector2Array = PackedVector2Array()
var _tails: Array[PackedVector2Array] = []
var _dash_from: PackedVector2Array = PackedVector2Array()
var _dash_to: PackedVector2Array = PackedVector2Array()
## Zeit seit Beginn des Sturzes bzw. der Neubildung (ms); negativ = keiner.
var _dash_ms: PackedFloat32Array = PackedFloat32Array()
var _reform_ms: PackedFloat32Array = PackedFloat32Array()
var _windup_share: float = 0.0
var _visible_count: int = 0
var _bursts: Array[Burst] = []
var _sparks: FxSparks = null
var _glow_layer: Node2D = null
var _lights: Array[PointLight2D] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _form_fx: EmberSpiritsFormFx = null
## Koloss: Größe des Geists als Vielfaches; sonst 1.
var _body_scale: float = 1.0
## Ab diesem Index sind die Geister welche des Geisterschwarms (auf Zeit).
var _swarm_from: int = 0


## Eine Explosion der Opferglut.
class Burst:
	extends RefCounted
	var point: Vector2
	var age_ms: float = 0.0
	var light: PointLight2D = null


static func create(config: EmberSpiritsConfig) -> EmberSpiritsView:
	var view := EmberSpiritsView.new()
	view.name = "EmberSpiritsView"
	view._look = config.look if config.look != null else EmberSpiritsLook.new()
	view._rng.randomize()
	view._sparks = FxSparks.create(view._look.max_sparks)
	view._sparks.drag_per_s = 1.5
	view._glow_layer = Node2D.new()
	view._glow_layer.name = "Glow"
	view._glow_layer.show_behind_parent = true
	view._glow_layer.material = FireballEffectView.additive_material()
	view._glow_layer.draw.connect(view._draw_glow_layer)
	view.add_child(view._glow_layer)
	view._form_fx = EmberSpiritsFormFx.create(view._look)
	view.add_child(view._form_fx)
	for _index in view._look.max_lights:
		var light := StartSpellFx.build_light(
			view._look.burst_radius_px * 1.6, view._look.burst_color
		)
		view.add_child(light)
		view._lights.append(light)
	return view


## Im Boss-Kampf: über dem Körper des Bosses, der erst nach dem Zaubernden in die Welt kommt.
func put_above_targets() -> void:
	z_index = _look.arena_z_index


## Zeigt die Geister um `center` (die Mitte der Figur) nach diesem Bild (`delta_ms`): die lebenden
## aus `pack`, neue Stöße zu `strikes` und Explosionen bei `bursts`; `picture` die Form der
## Talente (`null`: ohne, wie im Boss-Kampf).
func show_spirits(
	delta_ms: float,
	center: Vector2,
	pack: EmberSpiritPack,
	strikes: PackedVector2Array,
	bursts: PackedVector2Array,
	picture: EmberSpiritsPicture = null
) -> void:
	_center = center
	var count := pack.get_count()
	_swarm_from = count - pack.get_temporary_count()
	var is_colossus := picture != null and picture.form == EmberSpiritsTalents.Form.COLOSSUS
	_body_scale = _look.colossus_body_scale if is_colossus else 1.0
	_resize(count)
	var until_ms := pack.get_ms_until_attack()
	_windup_share = 0.0
	if _look.windup_ms > 0.0 and until_ms > 0.0 and until_ms <= _look.windup_ms:
		_windup_share = 1.0 - until_ms / _look.windup_ms
	var turn := pack.get_elapsed_ms() / 1000.0 * _look.orbit_turns_per_s * TAU
	var bob_turn := pack.get_elapsed_ms() / 1000.0 * _look.bob_per_s * TAU
	_visible_count = 0
	for index in count:
		var home := _home_of(index, count, turn, bob_turn)
		_track_life(index, pack.is_alive(index), home)
		if pack.is_alive(index):
			_visible_count += 1
			_drawn[index] = _place(index, home, delta_ms)
			_push_tail(index)
	_start_dashes(pack, strikes)
	for point in bursts:
		_start_burst(point)
	if not strikes.is_empty() and not is_muted:
		AudioService.play(SoundEvent.Id.EMBER_SPIRITS_STRIKE)
	_form_fx.show_form(picture, strikes, _get_flash_factor())
	queue_redraw()
	_glow_layer.queue_redraw()


## Die Optik der Formen (Stampfringe, Glutkugeln, Irrlichter).
func get_form_fx() -> EmberSpiritsFormFx:
	return _form_fx


## Größe der Geister als Vielfaches (Koloss größer als 1).
func get_body_scale() -> float:
	return _body_scale


## Wie viele Geister gerade zu sehen sind.
func get_visible_spirit_count() -> int:
	return _visible_count


## Wo Geist `index` gerade gezeichnet ist.
func get_spirit_position(index: int) -> Vector2:
	return _drawn[index]


## Stürzt sich Geist `index` gerade auf ein Ziel oder kehrt zurück?
func is_dashing(index: int) -> bool:
	return _dash_ms[index] >= 0.0


## Nimmt die Meute gerade Anlauf (0 = nein, 1 = gleich stoßen sie)?
func get_windup_share() -> float:
	return _windup_share


func get_spark_count() -> int:
	return _sparks.get_count()


func get_burst_count() -> int:
	return _bursts.size()


## Die Lichter, die gerade leuchten.
func get_lit_count() -> int:
	var count := 0
	for light in _lights:
		if light.enabled:
			count += 1
	return count


## Lässt Funken, Explosionen und Flackern um `delta_s` Sekunden altern.
func advance(delta_s: float) -> void:
	_time_s += delta_s
	var delta_ms := delta_s * 1000.0
	_sparks.advance(delta_ms)
	_form_fx.advance(delta_s)
	var running: Array[Burst] = []
	for burst in _bursts:
		burst.age_ms += delta_ms
		if burst.age_ms < _look.burst_ms:
			running.append(burst)
		elif burst.light != null:
			burst.light.enabled = false
	_bursts = running
	queue_redraw()
	_glow_layer.queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _resize(count: int) -> void:
	while _was_alive.size() < count:
		_was_alive.append(false)
		_drawn.append(_center)
		_tails.append(PackedVector2Array())
		_dash_from.append(Vector2.ZERO)
		_dash_to.append(Vector2.ZERO)
		_dash_ms.append(-1.0)
		_reform_ms.append(-1.0)
	while _was_alive.size() > count:
		# Ein Geist des Schwarms erlischt (ohne Neubildung): Funken stieben auf.
		if _was_alive.back():
			_emit_fade(_drawn[_drawn.size() - 1])
		_was_alive.pop_back()
		_drawn.remove_at(_drawn.size() - 1)
		_tails.pop_back()
		_dash_from.remove_at(_dash_from.size() - 1)
		_dash_to.remove_at(_dash_to.size() - 1)
		_dash_ms.remove_at(_dash_ms.size() - 1)
		_reform_ms.remove_at(_reform_ms.size() - 1)


## Sein Platz im Kreis um die Figur, mit Wippen und (beim Anlauf) näher an der Figur.
func _home_of(index: int, count: int, turn: float, bob_turn: float) -> Vector2:
	var angle := turn + TAU * index / count
	var home := _center + Vector2.from_angle(angle) * _look.orbit_radius_px
	home.y += sin(bob_turn + index * 1.3) * _look.bob_px
	return home.move_toward(_center, _look.windup_pull_px * _windup_share)


## Erlischt ein Geist, stieben Funken auf; bildet er sich neu, fliegen Funken zusammen.
func _track_life(index: int, is_alive: bool, home: Vector2) -> void:
	var was_alive := _was_alive[index]
	_was_alive[index] = is_alive
	if was_alive and not is_alive:
		_dash_ms[index] = -1.0
		_tails[index] = PackedVector2Array()
		_emit_fade(_drawn[index])
	elif is_alive and not was_alive:
		_drawn[index] = home
		_reform_ms[index] = 0.0
		# Geister des Schwarms kommen im Gedränge oft: ohne eigenen Ton.
		if not is_muted and index < _swarm_from:
			AudioService.play(SoundEvent.Id.EMBER_SPIRIT_REFORM)
		for _spark in _look.reform_spark_count:
			var offset := Vector2.from_angle(_rng.randf() * TAU) * _look.reform_spread_px
			var life := _look.reform_ms
			_emit(home + offset, -offset / (life / 1000.0), life)


## Wo der Geist in diesem Bild ist: im Sturz zum Ziel und zurück, sonst an seinem Platz.
func _place(index: int, home: Vector2, delta_ms: float) -> Vector2:
	if _reform_ms[index] >= 0.0:
		_reform_ms[index] += delta_ms
		if _reform_ms[index] >= _look.reform_ms:
			_reform_ms[index] = -1.0
	if _dash_ms[index] < 0.0:
		return home
	_dash_ms[index] += delta_ms
	var dash_age := _dash_ms[index]
	if dash_age < _look.dash_ms:
		var share := dash_age / _look.dash_ms
		return _dash_from[index].lerp(_dash_to[index], share * share)
	var back := (dash_age - _look.dash_ms) / _look.return_ms
	if back >= 1.0:
		_dash_ms[index] = -1.0
		return home
	return _dash_to[index].lerp(home, 1.0 - pow(1.0 - back, 2.0))


func _push_tail(index: int) -> void:
	var tail := _tails[index]
	tail.insert(0, _drawn[index])
	while tail.size() > _look.tail_point_count:
		tail.remove_at(tail.size() - 1)
	_tails[index] = tail


## Der k-te Stoß gehört dem k-ten lebenden Geist (wie im Zauber: Geist k auf den k-nächsten).
func _start_dashes(pack: EmberSpiritPack, strikes: PackedVector2Array) -> void:
	var alive := pack.get_alive_indices()
	if alive.is_empty():
		return
	for strike_index in strikes.size():
		var index := alive[strike_index % alive.size()]
		_dash_from[index] = _drawn[index]
		_dash_to[index] = strikes[strike_index]
		_dash_ms[index] = 0.0


## Ein Geist erlischt: Funken stieben nach oben auseinander.
func _emit_fade(at: Vector2) -> void:
	for _spark in _look.fade_spark_count:
		var velocity := Vector2(_rng.randf_range(-0.6, 0.6), -1.0) * _look.spark_speed_px_per_s
		_emit(at, velocity * _rng.randf_range(0.5, 1.0), _look.spark_life_ms)


func _start_burst(point: Vector2) -> void:
	var burst := Burst.new()
	burst.point = point
	_bursts.append(burst)
	if not is_muted:
		AudioService.play(SoundEvent.Id.EMBER_SPIRITS_BURST)
	for _spark in _look.burst_spark_count:
		var velocity := Vector2.from_angle(_rng.randf() * TAU) * _look.spark_speed_px_per_s * 2.0
		_emit(point, velocity * _rng.randf_range(0.5, 1.0), _look.spark_life_ms)
	var energy := _look.burst_light_energy * _get_flash_factor()
	if energy <= 0.0:
		return
	for light in _lights:
		if light.enabled:
			continue
		light.position = point
		light.energy = energy
		light.enabled = true
		burst.light = light
		return


func _emit(at: Vector2, velocity: Vector2, life_ms: float) -> void:
	_sparks.emit(at, velocity, life_ms, _look.spark_color, _look.spark_width_px)


func _draw() -> void:
	var flicker := _look.flicker_amount * _get_flash_factor()
	for index in _drawn.size():
		if not _was_alive[index]:
			continue
		var grow := 1.0
		if _reform_ms[index] >= 0.0:
			grow = clampf(_reform_ms[index] / _look.reform_ms, 0.0, 1.0)
		var wave := sin(_time_s * _look.flicker_per_s * TAU + index * 2.1)
		var size := _look.body_radius_px * grow * (1.0 + _windup_share * 0.25 + wave * flicker)
		_draw_body(_drawn[index], size * _get_scale_of(index), wave * flicker, index)


## Größe des Geists `index` als Vielfaches: Koloss groß, Geister des Schwarms klein.
func _get_scale_of(index: int) -> float:
	return _look.swarm_body_scale if index >= _swarm_from else _body_scale


## Der Flammenkörper: unten rund, oben eine flackernde Spitze, innen hell, mit zwei Augen.
func _draw_body(at: Vector2, radius: float, sway: float, index: int) -> void:
	if radius <= 0.5:
		return
	var tip := at + Vector2(sway * radius * 2.0, -radius * (1.0 + _look.flame_height_share))
	var outline := PackedVector2Array([tip])
	for step in BODY_POINT_COUNT + 1:
		var angle := -PI / 2.0 + 0.7 + (TAU - 1.4) * step / BODY_POINT_COUNT
		outline.append(at + Vector2.from_angle(angle) * radius)
	var is_swarm := index >= _swarm_from
	draw_colored_polygon(outline, _look.swarm_body_color if is_swarm else _look.body_color)
	var core := PackedVector2Array()
	for point in outline:
		core.append(at + (point - at) * 0.55 + Vector2(0.0, radius * 0.2))
	draw_colored_polygon(core, _look.swarm_core_color if is_swarm else _look.core_color)
	if _look.eye_radius_px <= 0.0:
		return
	var look_side := 1.0 if (_dash_to[index].x - at.x) >= 0.0 or _dash_ms[index] < 0.0 else -1.0
	var eye_y := at.y + radius * 0.05
	var face := clampf(radius / _look.body_radius_px, 0.3, 3.0)
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(at.x + (side * _look.eye_spacing_px * face / 2.0 + look_side), eye_y)
		draw_circle(eye, _look.eye_radius_px * face, _look.eye_color)


func _draw_glow_layer() -> void:
	for index in _drawn.size():
		if not _was_alive[index]:
			continue
		var tail := _tails[index]
		for point_index in range(1, tail.size()):
			var share := 1.0 - float(point_index) / tail.size()
			var color := _look.tail_color
			color.a *= share
			_glow_layer.draw_line(
				tail[point_index - 1],
				tail[point_index],
				color,
				_look.tail_width_px * share * _get_scale_of(index),
				true
			)
		var glow := _look.swarm_glow_color if index >= _swarm_from else _look.glow_color
		glow.a *= 1.0 + _windup_share
		StartSpellFx.draw_glow(
			_glow_layer, _drawn[index], _look.glow_radius_px * _get_scale_of(index), glow
		)
	for burst in _bursts:
		var share := burst.age_ms / _look.burst_ms
		var color := _look.burst_color
		color.a *= 1.0 - share
		var radius := _look.burst_radius_px * (1.0 - pow(1.0 - share, 3.0))
		StartSpellFx.draw_glow(
			_glow_layer, burst.point, radius, Color(color, color.a * 0.5 * _get_flash_factor())
		)
		_glow_layer.draw_arc(burst.point, radius, 0.0, TAU, 40, color, 5.0 * (1.0 - share), true)
	_sparks.draw(_glow_layer)


func _get_flash_factor() -> float:
	var content := GameState.game_content
	return ElementFireballLooks.get_flash_factor(
		content.element_config if content != null else null
	)

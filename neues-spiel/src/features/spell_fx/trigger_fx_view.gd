class_name TriggerFxView
extends Node2D
## Die Optik der Auslöser (PRD Zauber, Auslöser, Runenwörter 5.5, Etappe 12), im Dungeon (unter der
## Ansicht der Geschosse, über den Gegnern) und im Boss-Kampf (am `PlayerSpellcaster`, über den
## Zielen). Ein ausgelöster Zauber ist zu erkennen: Ein Lichtfaden läuft vom Auslöser (Krit-Treffer,
## Leiche, Blink-Startpunkt, Figur) in einem leichten Bogen zur Stabspitze, in der Akzentfarbe des
## gebundenen Zaubers, und lässt sie aufleuchten (Schein, Ring, Funken, kurzes Licht). Der Widerhall
## zeigt zwei Echo-Ringe am getroffenen Ziel, der Todesfunke eine Nova bis an ihren Umkreis, die
## Überladung eine Entladung mit gezackten Blitzen an der Stabspitze, je in der Akzentfarbe ihrer
## Rune. „Blitzen verringern“ dämpft Licht und helle Flächen. Höchstens `max_effects` zugleich, ein
## weiterer fällt weg. Die Zeit läuft über `_process` (pausiert mit dem Spiel). Nur Darstellung.

## Die Arten der Effekte.
enum Kind { THREAD, REVERB, NOVA, OVERCHARGE }

## Stützpunkte eines Fadens (Bogen).
const THREAD_SEGMENTS: int = 14
## Ecken eines gezackten Blitzes der Überladung.
const BOLT_POINTS: int = 4

var _look: TriggerFxLook
var _player: PlayerCharacter
var _thread_color: Color = Color.WHITE
var _reverb_color: Color = Color.WHITE
var _nova_color: Color = Color.WHITE
var _overcharge_color: Color = Color.WHITE
var _effects: Array[Effect] = []
var _sparks: FxSparks
var _light: PointLight2D
var _light_left_ms: float = 0.0
## Abwechselnde Seite des Bogens, damit zwei Fäden nicht aufeinander liegen.
var _next_bend: float = 1.0


## Ein laufender Effekt.
class Effect:
	extends RefCounted
	var kind: Kind
	## Faden: der Auslöser; sonst die Mitte des Effekts.
	var start: Vector2
	## Faden und Überladung: die Stabspitze (folgt der Figur).
	var end: Vector2
	var color: Color
	var radius: float = 0.0
	var age_ms: float = 0.0
	var bend: float = 1.0
	## Ist der Faden an der Stabspitze angekommen (Funken und Licht einmal)?
	var has_arrived: bool = false


## Für die Figur `player` mit den Farben aus `catalog`; `spell_id` ist der gebundene Zauber (seine
## Akzentfarbe färbt den Faden).
static func create(
	catalog: RuneCatalog,
	player: PlayerCharacter,
	spell_id: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
) -> TriggerFxView:
	var view := TriggerFxView.new()
	view.name = "TriggerFx"
	view._look = catalog.trigger_look
	view._player = player
	view.material = FireballEffectView.additive_material()
	for skill_rune in catalog.skill_runes:
		if skill_rune.ability_id == spell_id:
			view._thread_color = skill_rune.accent_color
	view._reverb_color = _accent_of_effect(catalog, ReverbEffect)
	view._nova_color = _accent_of_effect(catalog, DeathSparkEffect)
	view._overcharge_color = _accent_of_effect(catalog, OverchargeEffect)
	view._sparks = FxSparks.create(view._look.max_sparks)
	view._sparks.drag_per_s = 2.5
	view._light = StartSpellFx.build_light(1.0, Color.WHITE)
	view.add_child(view._light)
	return view


## Ein Auslöser hat gezündet: ein Faden von `source` zur Stabspitze.
func show_trigger(source: Vector2) -> void:
	var muzzle := _player.get_muzzle_position()
	var effect := _add(Kind.THREAD, source, muzzle, _thread_color, 0.0)
	if effect != null:
		effect.bend = _next_bend
		_next_bend = -_next_bend


## Ein Widerhall trifft das Ziel an `at`.
func show_reverb(at: Vector2) -> void:
	_add(Kind.REVERB, at, at, _reverb_color, _look.echo_radius_px)


## Die Nova des Todesfunkens an `at` bis zum Umkreis `radius`.
func show_nova(at: Vector2, radius: float) -> void:
	if _add(Kind.NOVA, at, at, _nova_color, radius) == null:
		return
	_light_up(at, radius, _nova_color)
	for index in _look.nova_spark_count:
		var direction := Vector2.from_angle(TAU * index / maxf(1.0, _look.nova_spark_count))
		var speed := _look.nova_spark_speed_px_s * (0.7 + 0.3 * absf(sin(index * 1.7)))
		_sparks.emit(at, direction * speed, _look.spark_life_ms, _nova_color, _look.spark_width_px)


## Ein überladener Wurf: Entladung an der Stabspitze.
func show_overcharge() -> void:
	var muzzle := _player.get_muzzle_position()
	if _add(Kind.OVERCHARGE, muzzle, muzzle, _overcharge_color, _look.overcharge_radius_px) == null:
		return
	_light_up(muzzle, _look.overcharge_radius_px, _overcharge_color)


func get_active_count() -> int:
	return _effects.size()


func count_of(kind: Kind) -> int:
	var count := 0
	for effect in _effects:
		if effect.kind == kind:
			count += 1
	return count


func get_effect_start(index: int) -> Vector2:
	return _effects[index].start


func get_effect_end(index: int) -> Vector2:
	return _effects[index].end


func get_effect_color(index: int) -> Color:
	return _effects[index].color


func get_effect_radius(index: int) -> float:
	return _effects[index].radius


func get_thread_color() -> Color:
	return _thread_color


func get_light_energy() -> float:
	return _light.energy if _light.enabled else 0.0


## Wie lange ein Effekt dieser Art läuft, in Millisekunden.
func get_duration_ms(kind: Kind) -> float:
	match kind:
		Kind.THREAD:
			return _look.thread_travel_ms + _look.thread_linger_ms + _look.flare_ms
		Kind.REVERB:
			return _look.echo_ms + _look.echo_delay_ms
		Kind.NOVA:
			return _look.nova_ms
	return _look.overcharge_ms


## Lässt alles um `delta_s` Sekunden altern.
func advance(delta_s: float) -> void:
	if _effects.is_empty() and _sparks.get_count() == 0 and not _light.enabled:
		return
	var delta_ms := delta_s * 1000.0
	var muzzle := _player.get_muzzle_position() if is_instance_valid(_player) else Vector2.ZERO
	var running: Array[Effect] = []
	for effect in _effects:
		effect.age_ms += delta_ms
		if effect.kind == Kind.THREAD or effect.kind == Kind.OVERCHARGE:
			effect.end = muzzle
		if effect.kind == Kind.OVERCHARGE:
			effect.start = muzzle
		if effect.kind == Kind.THREAD and not effect.has_arrived:
			_arrive_if_due(effect)
		if effect.age_ms < get_duration_ms(effect.kind):
			running.append(effect)
	_effects = running
	_sparks.advance(delta_ms)
	_light_left_ms -= delta_ms
	if _light.enabled and _light_left_ms <= 0.0:
		_light.enabled = false
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var flash := _get_flash_factor()
	for effect in _effects:
		match effect.kind:
			Kind.THREAD:
				_draw_thread(effect, flash)
			Kind.REVERB:
				_draw_echo(effect)
			Kind.NOVA:
				_draw_nova(effect, flash)
			Kind.OVERCHARGE:
				_draw_overcharge(effect, flash)
	_sparks.draw(self)


func _add(kind: Kind, start: Vector2, end: Vector2, color: Color, radius: float) -> Effect:
	if _effects.size() >= _look.max_effects:
		return null
	var effect := Effect.new()
	effect.kind = kind
	effect.start = start
	effect.end = end
	effect.color = color
	effect.radius = radius
	_effects.append(effect)
	queue_redraw()
	return effect


## Der Faden ist an der Stabspitze: Funken und Licht, einmal.
func _arrive_if_due(effect: Effect) -> void:
	if effect.age_ms < _look.thread_travel_ms:
		return
	effect.has_arrived = true
	_light_up(effect.end, _look.flare_radius_px, effect.color)
	for index in _look.flare_spark_count:
		var direction := Vector2.from_angle(TAU * index / maxf(1.0, _look.flare_spark_count) + 0.4)
		var velocity := direction * _look.flare_spark_speed_px_s
		_sparks.emit(effect.end, velocity, _look.spark_life_ms, effect.color, _look.spark_width_px)


func _light_up(at: Vector2, radius: float, color: Color) -> void:
	var energy := _look.light_energy * _get_flash_factor()
	if energy <= 0.0:
		return
	_light.position = at
	_light.color = color
	_light.texture_scale = radius * 2.0 / StartSpellFx.GLOW_TEXTURE_SIZE_PX
	_light.energy = energy
	_light.enabled = true
	_light_left_ms = _look.light_ms


## Faden: Die Spitze läuft vom Auslöser zur Stabspitze, nach `thread_linger_ms` folgt das Ende;
## danach leuchtet die Stabspitze nach.
func _draw_thread(effect: Effect, flash: float) -> void:
	var travel := _look.thread_travel_ms
	var head := _ease_out(clampf(effect.age_ms / travel, 0.0, 1.0))
	var tail := _ease_out(clampf((effect.age_ms - _look.thread_linger_ms) / travel, 0.0, 1.0))
	if tail < 1.0:
		var points := PackedVector2Array()
		for index in THREAD_SEGMENTS + 1:
			points.append(_thread_point(effect, lerpf(tail, head, float(index) / THREAD_SEGMENTS)))
		var glow := effect.color
		glow.a = _look.thread_glow_alpha * (1.0 - tail * 0.5)
		draw_polyline(points, glow, _look.thread_glow_width_px, true)
		var core := effect.color.lerp(Color.WHITE, _look.thread_core_whiten)
		core.a = 1.0 - tail * 0.6
		draw_polyline(points, core, _look.thread_core_width_px, true)
		if head < 1.0:
			var head_color := core
			head_color.a = 0.9 * flash
			StartSpellFx.draw_glow(
				self, _thread_point(effect, head), _look.thread_head_radius_px, head_color
			)
	var flare_age := effect.age_ms - travel
	if flare_age < 0.0:
		return
	var share := clampf(flare_age / (_look.thread_linger_ms + _look.flare_ms), 0.0, 1.0)
	var fade := (1.0 - share) * (1.0 - share)
	var glow_color := effect.color
	glow_color.a = _look.flare_alpha * flash * fade
	StartSpellFx.draw_glow(
		self, effect.end, _look.flare_radius_px * (0.6 + 0.6 * share), glow_color
	)
	var ring := effect.color.lerp(Color.WHITE, 0.3)
	ring.a = fade
	draw_arc(
		effect.end,
		_look.flare_radius_px * (0.35 + 0.75 * share),
		0.0,
		TAU,
		28,
		ring,
		maxf(1.0, 3.0 * (1.0 - share)),
		true
	)


## Ein Punkt auf dem Bogen des Fadens (`share` 0 = Auslöser, 1 = Stabspitze).
func _thread_point(effect: Effect, share: float) -> Vector2:
	var line := effect.end - effect.start
	var side := line.orthogonal().normalized() * _look.thread_arc_px * effect.bend
	var control := effect.start + line * 0.5 + side
	var near := effect.start.lerp(control, share)
	var far := control.lerp(effect.end, share)
	return near.lerp(far, share)


## Widerhall: zwei Ringe nacheinander, die sich ausbreiten und verblassen.
func _draw_echo(effect: Effect) -> void:
	for ring_index in 2:
		var local := effect.age_ms - ring_index * _look.echo_delay_ms
		if local < 0.0 or local > _look.echo_ms:
			continue
		var share := local / _look.echo_ms
		var radius := effect.radius * (0.35 + 0.65 * _ease_out(share))
		var color := effect.color
		color.a = pow(1.0 - share, 1.5)
		draw_arc(
			effect.start,
			radius,
			0.0,
			TAU,
			32,
			color,
			maxf(1.0, _look.echo_width_px * (1.0 - share * 0.5)),
			true
		)
		if ring_index == 0:
			color.a *= 0.35
			StartSpellFx.draw_glow(self, effect.start, radius * 0.7, color)


## Nova: Schein und Ring wachsen bis zum Umkreis, die Mitte blitzt zu Beginn hell.
func _draw_nova(effect: Effect, flash: float) -> void:
	var share := clampf(effect.age_ms / _look.nova_ms, 0.0, 1.0)
	var radius := effect.radius * (1.0 - pow(1.0 - share, 3.0))
	var fill := effect.color
	fill.a = _look.nova_fill_alpha * flash * (1.0 - share)
	StartSpellFx.draw_glow(self, effect.start, maxf(1.0, radius), fill)
	var ring := effect.color
	ring.a = 1.0 - share
	draw_arc(
		effect.start,
		maxf(1.0, radius),
		0.0,
		TAU,
		40,
		ring,
		maxf(1.0, _look.nova_ring_width_px * (1.0 - share * 0.6)),
		true
	)
	var core := Color(1.0, 1.0, 1.0, 0.6 * flash * pow(1.0 - share, 3.0))
	StartSpellFx.draw_glow(self, effect.start, effect.radius * 0.35, core)


## Überladung: Schein an der Stabspitze, gezackte Blitze springen heraus, ein Ring breitet sich aus.
func _draw_overcharge(effect: Effect, flash: float) -> void:
	var share := clampf(effect.age_ms / _look.overcharge_ms, 0.0, 1.0)
	var fade := (1.0 - share) * (1.0 - share)
	var glow := effect.color
	glow.a = 0.75 * flash * fade
	StartSpellFx.draw_glow(self, effect.start, effect.radius * (0.5 + 0.5 * share), glow)
	var bolt := effect.color.lerp(Color.WHITE, 0.4)
	bolt.a = 1.0 - share
	var reach := effect.radius * (0.4 + 0.6 * _ease_out(share))
	for index in _look.overcharge_bolt_count:
		var angle := TAU * index / maxf(1.0, _look.overcharge_bolt_count) + effect.age_ms * 0.004
		var direction := Vector2.from_angle(angle)
		var points := PackedVector2Array([effect.start])
		for step in range(1, BOLT_POINTS + 1):
			var along := reach * step / BOLT_POINTS
			var jitter := sin(index * 3.1 + step * 2.3 + effect.age_ms * 0.05) * reach * 0.12
			points.append(effect.start + direction * along + direction.orthogonal() * jitter)
		draw_polyline(points, bolt, 2.0, true)
	var ring := effect.color
	ring.a = fade
	draw_arc(effect.start, reach, 0.0, TAU, 32, ring, 2.5, true)


func _get_flash_factor() -> float:
	return _look.reduced_flash_factor if InterfaceService.is_flashing_reduced() else 1.0


static func _ease_out(share: float) -> float:
	return 1.0 - (1.0 - share) * (1.0 - share)


## Die Akzentfarbe der Unterstützungs-Rune, die diesen Effekt gibt (weiß, wenn es keine gibt).
static func _accent_of_effect(catalog: RuneCatalog, effect_type: Variant) -> Color:
	for rune in catalog.support_runes:
		for effect in rune.effects_by_level:
			if effect != null and is_instance_of(effect, effect_type):
				return rune.accent_color
	return Color.WHITE

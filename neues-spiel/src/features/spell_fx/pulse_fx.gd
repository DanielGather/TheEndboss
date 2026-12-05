class_name PulseFx
extends StartSpellFx
## Die Optik und die Töne des Pulsschlags (PRD Kettenblitz/Pulsschlag 7) im Dungeon und im
## Boss-Kampf: je Puls eine Welle aus dem Pool (`PulseWaveEffect`, höchstens `max_waves`
## gleichzeitig; eine weitere fällt weg), auch wenn niemand im Kreis war (Boss-Kampf: man sieht,
## dass gezaubert wurde und wie weit der Puls reicht). Die Stärke der Welle folgt dem Schaden
## (`PulseConfig.edge_damage_percent` am Rand). Lichter (nur bei Krits) höchstens
## `max_highlight_lights` gleichzeitig, Glut nur bis `particle_enemy_limit` Gegnern. Die Formen
## der Talente (`show_pulse`, nur im Dungeon): die Feuerwalze als Halbkreis in Laufrichtung, die
## Implosion von außen nach innen mit Glutstrichen zur Mitte.

var _config: PulseConfig = null
var _look: PulseLook = null
var _waves: Array[PulseWaveEffect] = []


static func create(config: PulseConfig, elements: ElementConfig) -> PulseFx:
	var fx := PulseFx.new()
	fx.name = "PulseFx"
	fx._config = config
	fx._look = config.look
	fx._setup_base(config.traits.get_element(), elements, config.look.arena_z_index)
	fx._ground.draw.connect(fx._draw_ground)
	return fx


func show_strike(
	origin: Vector2,
	_aim_point: Vector2,
	impacts: Array[SpellImpact],
	radius: float,
	element: Element.Kind,
	pull_px: float = 0.0
) -> void:
	_play(origin, impacts, radius, element, pull_px, Vector2.ZERO, false)


## Ein Puls des Dungeons mit seiner Form (`AreaPulse.facing`, `runs_inward`): Mitte und Radius aus
## dem Puls, `impacts` seine Treffer.
func show_pulse(
	pulse: AreaPulse, impacts: Array[SpellImpact], element: Element.Kind, pull_px: float = 0.0
) -> void:
	_play(pulse.center, impacts, pulse.radius, element, pull_px, pulse.facing, pulse.runs_inward)


func _play(
	origin: Vector2,
	impacts: Array[SpellImpact],
	radius: float,
	element: Element.Kind,
	pull_px: float,
	facing: Vector2,
	inward: bool
) -> void:
	StartSpellFx._play_strike_sounds(
		impacts, SoundEvent.Id.PULSE_CAST, SoundEvent.Id.PULSE_HIT, SoundEvent.Id.PULSE_CRIT
	)
	var wave := _take_free()
	if wave == null:
		return
	var is_crit := false
	for impact in impacts:
		is_crit = is_crit or impact.damage_roll.is_crit
	wave.play(
		origin,
		radius,
		_config.edge_damage_percent,
		get_colors(element),
		get_flash_factor(),
		_allows_particles(),
		is_crit and _look.crit_light_energy > 0.0 and get_lit_count() < _max_lights(),
		pull_px,
		facing,
		inward
	)
	_ground.queue_redraw()


## Welle, Kern, Glut und Brandspur in diesem Element: die des Looks, mit einer Wechsel-Rune die des
## neuen Elements (`ElementLook`).
func get_colors(element: Element.Kind) -> Array[Color]:
	var element_look := get_element_look(element)
	if element_look == null:
		return [_look.wave_color, _look.core_color, _look.ember_color, _look.scorch_color]
	var scorch := element_look.condition_color.darkened(0.5)
	scorch.a = _look.scorch_color.a
	return [
		element_look.condition_color,
		element_look.condition_highlight_color,
		element_look.condition_highlight_color,
		scorch,
	]


func get_active_count() -> int:
	var count := 0
	for wave in _waves:
		if wave.is_active():
			count += 1
	return count


## Wie viele laufende Wellen gerade ein Licht haben.
func get_lit_count() -> int:
	var count := 0
	for wave in _waves:
		if wave.has_light():
			count += 1
	return count


## Die Wellen des Pools (laufende und freie).
func get_waves() -> Array[PulseWaveEffect]:
	return _waves


func advance(delta_s: float) -> void:
	var any_active := false
	for wave in _waves:
		if wave.is_active():
			wave.advance(delta_s * 1000.0)
			any_active = true
	if any_active:
		_ground.queue_redraw()


func _take_free() -> PulseWaveEffect:
	for wave in _waves:
		if not wave.is_active():
			return wave
	if _waves.size() >= _look.max_waves:
		return null
	var wave := PulseWaveEffect.create(_look)
	add_child(wave)
	_waves.append(wave)
	return wave


func _draw_ground() -> void:
	for wave in _waves:
		wave.draw_ground(_ground)

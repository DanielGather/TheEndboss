extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 7, Etappe 6): Der Pulsschlag ist sichtbar. Je Puls eine Welle aus
# einem Pool (höchstens `max_waves`, wiederverwendet), auch ohne Treffer. Die Front läuft in
# `expand_ms` bis zum Radius; die Stärke der Welle folgt dem Schaden (Mitte 1, am Rand
# `edge_damage_percent`). Danach ist die Druckwelle unsichtbar (sie kostet dann nichts), die
# Brandspur verblasst. Licht nur bei Krits; „Blitzen verringern“ dämpft Kern und Licht; über
# `particle_enemy_limit` Gegnern keine Glut. Werte aus der echten Config.

const PULSE_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const ELEMENTS_PATH: String = "res://src/config/combat/element_config.tres"
const RADIUS: float = 150.0
const FRAME_S: float = 0.016
## Obergrenze der Bilder, die ein Test wartet (Regel: Warteschleifen immer mit Obergrenze).
const MAX_FRAMES: int = 400

var _config: PulseConfig
var _look: PulseLook
var _elements: ElementConfig
var _fx: PulseFx


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(PULSE_PATH) as PulseConfig
	_look = _config.look
	_elements = load(ELEMENTS_PATH) as ElementConfig
	_fx = PulseFx.create(_config, _elements)
	add_child_autofree(_fx)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	AudioTestHelper.restore()


func _pulse(is_crit: bool = false, element: Element.Kind = Element.Kind.FIRE) -> PulseWaveEffect:
	var impacts: Array[SpellImpact] = [
		SpellImpact.create(0, Vector2(100, 0), DamageRoll.create(10.0, is_crit))
	]
	var before: Array[PulseWaveEffect] = []
	for wave in _fx.get_waves():
		if wave.is_active():
			before.append(wave)
	_fx.show_strike(Vector2(50, 60), Vector2.ZERO, impacts, RADIUS, element)
	for wave in _fx.get_waves():
		if wave.is_active() and not before.has(wave):
			return wave
	return null


func test_a_pulse_shows_a_wave_around_its_center_with_its_radius() -> void:
	var wave := _pulse()

	assert_eq(_fx.get_active_count(), 1)
	assert_eq(wave.get_center(), Vector2(50, 60))
	assert_eq(wave.get_radius(), RADIUS)
	assert_true(wave.is_wave_visible())


func test_a_pulse_without_hits_still_shows_its_wave() -> void:
	var none: Array[SpellImpact] = []

	_fx.show_strike(Vector2.ZERO, Vector2.ZERO, none, RADIUS, Element.Kind.FIRE)

	assert_eq(_fx.get_active_count(), 1)


func test_the_front_runs_from_the_center_to_the_radius() -> void:
	var wave := _pulse()
	assert_eq(wave.get_front_radius(), 0.0)

	wave.advance(_look.expand_ms / 2.0)
	assert_almost_eq(wave.get_front_radius(), RADIUS * (1.0 - pow(0.5, 3.0)), 0.001)
	wave.advance(_look.expand_ms / 2.0)

	assert_almost_eq(wave.get_front_radius(), RADIUS, 0.001)


func test_the_strength_of_the_wave_follows_the_damage() -> void:
	var wave := _pulse()
	assert_almost_eq(wave.get_wave_strength(), 1.0, 0.0001, "in der Mitte voll")

	wave.advance(_look.expand_ms)

	assert_almost_eq(wave.get_wave_strength(), _config.edge_damage_percent / 100.0, 0.0001)


func test_after_the_expansion_the_distortion_is_hidden_and_the_trail_fades() -> void:
	var wave := _pulse()

	wave.advance(_look.expand_ms + 1.0)

	assert_false(wave.is_wave_visible(), "die Brechung kostet danach nichts")
	assert_true(wave.is_active(), "die Brandspur liegt noch")
	wave.advance(wave.get_total_ms())
	assert_false(wave.is_active())


func test_the_core_flashes_and_reduced_flashing_dims_it() -> void:
	var bright := _pulse()
	assert_almost_eq(bright.get_core_alpha(), 1.0, 0.0001)
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))

	var dimmed := _pulse()

	assert_almost_eq(dimmed.get_core_alpha(), _elements.reduced_flash_factor, 0.0001)
	bright.advance(_look.core_flash_ms)
	assert_almost_eq(bright.get_core_alpha(), 0.0, 0.0001)


func test_only_a_crit_lights_up_and_reduced_flashing_dims_the_light() -> void:
	assert_false(_pulse().has_light())
	var bright := _pulse(true)
	assert_true(bright.has_light())
	assert_almost_eq(bright.get_light_energy(), _look.crit_light_energy, 0.0001)
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))
	for wave in _fx.get_waves():
		wave.advance(wave.get_total_ms())

	var dimmed := _pulse(true)

	assert_almost_eq(
		dimmed.get_light_energy(), _look.crit_light_energy * _elements.reduced_flash_factor, 0.0001
	)


func test_a_big_crowd_drops_the_embers() -> void:
	_fx.set_crowd_size(_elements.particle_enemy_limit + 1)
	assert_false(_pulse().has_particles())

	_fx.set_crowd_size(0)

	assert_true(_pulse().has_particles())


func test_over_the_cap_new_waves_are_dropped_and_finished_ones_are_reused() -> void:
	for index in _look.max_waves + 2:
		_pulse()
	var node_count := _fx.get_child_count()

	assert_eq(_fx.get_active_count(), _look.max_waves)
	for frame in MAX_FRAMES:
		if _fx.get_active_count() == 0:
			break
		_fx.advance(FRAME_S)
	assert_eq(_fx.get_active_count(), 0)
	_pulse()
	assert_eq(_fx.get_child_count(), node_count, "keine neuen Knoten")


func test_the_colors_are_its_own_or_those_of_a_switched_element() -> void:
	assert_eq(_pulse().get_wave_color(), _look.wave_color)

	var frost := _pulse(false, Element.Kind.FROST)

	var frost_look := _elements.get_element(Element.Kind.FROST).look
	assert_eq(frost.get_wave_color(), frost_look.condition_color)


func test_a_pulse_plays_cast_and_crit_once() -> void:
	AudioTestHelper.install_probe(
		(
			[SoundEvent.Id.PULSE_CAST, SoundEvent.Id.PULSE_HIT, SoundEvent.Id.PULSE_CRIT]
			as Array[SoundEvent.Id]
		)
	)

	_pulse(true)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.PULSE_CAST), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.PULSE_CRIT), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.PULSE_HIT), 0)


# Etappe 10: Mit der Rune Strudel wirbeln Glutstriche vom Rand zur Mitte, `vortex_duration_ms`
# lang (420 aus der Config); ohne Strudel keine.
func test_with_vortex_streaks_swirl_inward_for_their_duration() -> void:
	var plain := _pulse()
	assert_false(plain.shows_vortex())
	assert_eq(plain.get_vortex_progress(), -1.0)

	var impacts: Array[SpellImpact] = []
	_fx.show_strike(Vector2.ZERO, Vector2.ZERO, impacts, RADIUS, Element.Kind.FIRE, 45.0)
	var pulling: PulseWaveEffect = null
	for wave in _fx.get_waves():
		if wave.is_active() and wave != plain:
			pulling = wave
	assert_not_null(pulling)
	assert_true(pulling.shows_vortex())
	assert_eq(pulling.get_vortex_progress(), 0.0)
	pulling.advance(_look.vortex_duration_ms / 2.0)
	assert_almost_eq(pulling.get_vortex_progress(), 0.5, 0.0001)
	pulling.advance(_look.vortex_duration_ms / 2.0)
	assert_eq(pulling.get_vortex_progress(), -1.0, "vorbei")
	assert_gt(_look.vortex_streak_count, 0)

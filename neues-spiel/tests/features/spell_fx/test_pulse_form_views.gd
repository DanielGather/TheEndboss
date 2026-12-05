extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 7): Die Formen des Pulsschlags sehen im Kampf anders
# aus. Die Feuerwalze ist ein Halbkreis in Laufrichtung (`AreaPulse.facing`), die Implosion läuft
# von außen nach innen und zeigt den Zug zur Mitte (`AreaPulse.runs_inward`), Zwillingspuls und
# Mittelschlag bleiben volle Ringe. Am Schaden ändert sich nichts. Werte aus der echten Config.

const PULSE_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const ELEMENTS_PATH: String = "res://src/config/combat/element_config.tres"
const FRAME_MS: float = 16.0
const MAX_FRAMES: int = 200

var _config: PulseConfig
var _fx: PulseFx


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(PULSE_PATH) as PulseConfig
	_fx = PulseFx.create(_config, load(ELEMENTS_PATH) as ElementConfig)
	add_child_autofree(_fx)


func after_each() -> void:
	AudioTestHelper.restore()


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		talents
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _walking(direction: Vector2) -> PulseStartSpell:
	var spell := PulseStartSpell.create(_config, 0)
	spell.note_figure_position(-direction * 10.0)
	spell.note_figure_position(Vector2.ZERO)
	return spell


func _enemies() -> Array[TargetCandidate]:
	return (
		[
			TargetCandidate.create("front", Vector2(60.0, 0.0), 0.0),
			TargetCandidate.create("near", Vector2(10.0, 5.0), 0.0),
		]
		as Array[TargetCandidate]
	)


func _new_wave() -> PulseWaveEffect:
	for wave in _fx.get_waves():
		if wave.is_active():
			return wave
	return null


func test_the_fire_roller_pulse_faces_the_walking_direction() -> void:
	var spell := _walking(Vector2.DOWN)
	spell.strike(
		_stats([FireRollerEffect.new()] as Array[AbilityUpgradeEffect]),
		Vector2.ZERO,
		"",
		[TargetCandidate.create("e", Vector2(0, 40), 0.0)] as Array[TargetCandidate],
		_rng()
	)

	assert_eq(spell.get_last_pulse().facing, Vector2.DOWN)
	assert_false(spell.get_last_pulse().runs_inward)


func test_a_plain_pulse_is_a_full_ring_running_outward() -> void:
	var spell := _walking(Vector2.RIGHT)
	spell.strike(_stats([] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "", _enemies(), _rng())

	assert_eq(spell.get_last_pulse().facing, Vector2.ZERO)
	assert_false(spell.get_last_pulse().runs_inward)


func test_the_implosion_runs_inward_but_its_center_strike_does_not() -> void:
	var spell := _walking(Vector2.RIGHT)
	var enemies := _enemies()
	spell.strike(
		_stats([ImplosionEffect.new()] as Array[AbilityUpgradeEffect]),
		Vector2.ZERO,
		"",
		enemies,
		_rng()
	)
	assert_true(spell.get_last_pulse().runs_inward)

	var fired: Array[AreaPulse] = []
	for _frame in MAX_FRAMES:
		fired.append_array(spell.advance_pulses(FRAME_MS, enemies))
		if not fired.is_empty():
			break

	assert_eq(fired.size(), 1, "der Mittelschlag")
	assert_false(fired[0].runs_inward)
	assert_eq(fired[0].facing, Vector2.ZERO)


func test_a_half_wave_masks_its_back_and_keeps_its_direction() -> void:
	var pulse := AreaPulse.create(Vector2(10, 20), 150.0, [] as Array[AbilityHit])
	pulse.facing = Vector2.UP

	_fx.show_pulse(pulse, [] as Array[SpellImpact], Element.Kind.FIRE)
	var wave := _new_wave()

	assert_eq(wave.get_facing(), Vector2.UP)
	assert_eq(wave.get_center(), Vector2(10, 20))
	assert_false(wave.runs_inward())


func test_an_inward_wave_starts_at_the_rim_and_shows_the_pull() -> void:
	var pulse := AreaPulse.create(Vector2.ZERO, 150.0, [] as Array[AbilityHit])
	pulse.runs_inward = true

	_fx.show_pulse(pulse, [] as Array[SpellImpact], Element.Kind.FIRE)
	var wave := _new_wave()
	var start := wave.get_front_radius()
	wave.advance(_config.look.expand_ms / 2.0)

	assert_true(wave.runs_inward())
	assert_almost_eq(start, 150.0, 0.001, "beginnt am Rand")
	assert_lt(wave.get_front_radius(), start, "läuft nach innen")
	assert_gte(wave.get_vortex_progress(), 0.0, "Glutstriche ziehen zur Mitte")


func test_a_reused_wave_forgets_the_form_of_the_last_pulse() -> void:
	var half := AreaPulse.create(Vector2.ZERO, 150.0, [] as Array[AbilityHit])
	half.facing = Vector2.LEFT
	half.runs_inward = true
	_fx.show_pulse(half, [] as Array[SpellImpact], Element.Kind.FIRE)
	var wave := _new_wave()
	for _frame in MAX_FRAMES:
		if not wave.is_active():
			break
		wave.advance(FRAME_MS)

	_fx.show_strike(Vector2.ZERO, Vector2.ZERO, [] as Array[SpellImpact], 150.0, Element.Kind.FIRE)

	assert_eq(wave.get_facing(), Vector2.ZERO)
	assert_false(wave.runs_inward())


func test_the_pool_holds_a_twin_pulse_with_triad_center_strike_and_echo() -> void:
	assert_gte(_config.look.max_waves, 8, "3 Pulse, Mittelschlag, Dornenschlag und Kopien zugleich")

extends GutTest

# Zum Strahlenkreuz (PRD Warlock-Mechaniken, Abschnitte 4 und 10) gibt es keine Referenz in TheIdle:
# alle Tests sind neu, die Erwartung von Hand gerechnet. Ablauf, Sichtbarkeit des Boss, Winkel und
# Drehung; Treffer in test_rotating_beams_ability_hits.gd. Schritte zu 100 ms, Abklingzeit 1 s,
# Startwinkel 0 und Uhrzeigersinn (nicht zufällig), sofern ein Test nichts anderes sagt. Der Zauber
# beginnt im 10. Schritt; danach: Ausblenden 4 Schritte (bis Schritt 14), Bodenkreis 6 (bis 20),
# Erscheinen 3 (bis 23), Vorwarnung 10 (bis 33), Drehen 60 (bis 93), Verblassen 3 (bis 96).

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const CENTER: Vector2 = Vector2(900.0, 506.5)
const STEP_MS: float = 100.0

var _config: WarlockRotatingBeamsConfig
var _rng: RandomNumberGenerator
var _far_player: CircleHitbox = CircleHitbox.create(Vector2(100.0, 100.0), 18.0)


func before_each() -> void:
	_config = WarlockRotatingBeamsConfig.new()
	_config.cooldown_s = 1.0
	_config.randomize_start_angle = false
	_config.random_direction = false
	# Feste Zeitachse der Tests: 6 s Drehung, ohne Richtungswechsel (eigene Tests unten).
	_config.active_sec = 6.0
	_config.change_direction = false
	_rng = RandomNumberGenerator.new()
	_rng.seed = 1


func _step(
	ability: RotatingBeamsAbility,
	can_start: bool = true,
	is_available: bool = true,
	cooldown_multiplier: float = 1.0,
	telegraph_multiplier: float = 1.0
) -> WarlockAbilityTick:
	return ability.advance(
		STEP_MS,
		CENTER,
		_far_player,
		ARENA,
		cooldown_multiplier,
		telegraph_multiplier,
		can_start,
		is_available,
		_rng
	)


## Eine Fähigkeit nach so vielen Schritten (alle mit den Standardwerten).
func _after(step_count: int) -> RotatingBeamsAbility:
	var ability := RotatingBeamsAbility.create(_config)
	for step in step_count:
		_step(ability)
	return ability


# --- Ablauf ---


func test_nothing_starts_before_the_cooldown_has_passed() -> void:
	var ability := _after(9)

	assert_eq(ability.get_state(), RotatingBeamsAbility.State.IDLE)
	assert_false(ability.is_active())


func test_the_sequence_runs_through_all_states_in_order() -> void:
	var expected_state_at_step: Dictionary[int, RotatingBeamsAbility.State] = {
		10: RotatingBeamsAbility.State.TELEPORT_OUT,
		13: RotatingBeamsAbility.State.TELEPORT_OUT,
		14: RotatingBeamsAbility.State.MARKER,
		19: RotatingBeamsAbility.State.MARKER,
		20: RotatingBeamsAbility.State.TELEPORT_IN,
		22: RotatingBeamsAbility.State.TELEPORT_IN,
		23: RotatingBeamsAbility.State.TELEGRAPH,
		32: RotatingBeamsAbility.State.TELEGRAPH,
		33: RotatingBeamsAbility.State.ACTIVE,
		92: RotatingBeamsAbility.State.ACTIVE,
		93: RotatingBeamsAbility.State.FADE_OUT,
		95: RotatingBeamsAbility.State.FADE_OUT,
		96: RotatingBeamsAbility.State.IDLE,
	}
	var ability := RotatingBeamsAbility.create(_config)

	for step in range(1, 97):
		_step(ability)
		if expected_state_at_step.has(step):
			assert_eq(ability.get_state(), expected_state_at_step[step], "Schritt %d" % step)


func test_the_cast_of_the_boss_starts_when_it_arrives_in_the_middle() -> void:
	var ability := RotatingBeamsAbility.create(_config)
	var casts: Array[int] = []

	for step in range(1, 40):
		if _step(ability).did_cast:
			casts.append(step)

	assert_eq(casts, [20] as Array[int])


func test_the_arrival_is_reported_once() -> void:
	var ability := _after(19)
	assert_false(ability.consume_arrival())

	_step(ability)

	assert_true(ability.consume_arrival())
	assert_false(ability.consume_arrival())


func test_no_second_cast_starts_while_the_sequence_runs() -> void:
	var ability := RotatingBeamsAbility.create(_config)
	var starts := 0
	var was_active := false

	for step in 100:
		_step(ability)
		starts += 1 if ability.is_active() and not was_active else 0
		was_active = ability.is_active()

	assert_eq(starts, 1)


func test_the_cooldown_factor_is_applied_at_the_cast() -> void:
	var ability := _after(9)

	_step(ability, true, true, 0.6)

	assert_almost_eq(ability.get_ms_until_next_cast(), 600.0, 0.001)


func test_the_telegraph_factor_shortens_the_warning() -> void:
	var ability := RotatingBeamsAbility.create(_config)
	for step in 9:
		_step(ability)
	_step(ability, true, true, 1.0, 0.5)
	for step in 13:
		_step(ability)
	assert_eq(ability.get_state(), RotatingBeamsAbility.State.TELEGRAPH, "Schritt 23")

	for step in 4:
		_step(ability)
	assert_eq(ability.get_state(), RotatingBeamsAbility.State.TELEGRAPH, "Schritt 27")

	_step(ability)
	assert_eq(ability.get_state(), RotatingBeamsAbility.State.ACTIVE, "500 ms sind um")


func test_the_clock_waits_while_the_phase_does_not_release_the_beams() -> void:
	var ability := RotatingBeamsAbility.create(_config)

	for step in 50:
		_step(ability, true, false)

	assert_eq(ability.get_state(), RotatingBeamsAbility.State.IDLE)
	assert_eq(ability.get_ms_until_next_cast(), 1000.0)


func test_a_blocked_start_waits_and_then_casts() -> void:
	var ability := RotatingBeamsAbility.create(_config)
	for step in 30:
		_step(ability, false)
	assert_eq(ability.get_state(), RotatingBeamsAbility.State.IDLE)

	_step(ability)

	assert_eq(ability.get_state(), RotatingBeamsAbility.State.TELEPORT_OUT)


func test_a_requested_cast_ignores_cooldown_and_phase_but_not_a_blocked_start() -> void:
	var ability := RotatingBeamsAbility.create(_config)
	ability.request_cast()
	_step(ability, false, false)
	assert_eq(ability.get_state(), RotatingBeamsAbility.State.IDLE, "gesperrt")

	ability.request_cast()
	_step(ability, true, false)

	assert_eq(ability.get_state(), RotatingBeamsAbility.State.TELEPORT_OUT)


# --- Sichtbarkeit und Treffbarkeit des Boss ---


func test_the_boss_fades_out_is_gone_and_fades_in() -> void:
	# Ausblenden 400 ms: nach 3 Schritten 75 % durch, also Deckkraft 0,25. Erscheinen 300 ms: nach
	# einem Schritt ein Drittel.
	assert_almost_eq(_after(13).get_boss_opacity(), 0.25, 0.0001)
	assert_eq(_after(14).get_boss_opacity(), 0.0, "Bodenkreis")
	assert_eq(_after(19).get_boss_opacity(), 0.0)
	assert_eq(_after(20).get_boss_opacity(), 0.0, "Ankunft")
	assert_almost_eq(_after(21).get_boss_opacity(), 1.0 / 3.0, 0.0001)
	assert_eq(_after(23).get_boss_opacity(), 1.0)
	assert_eq(_after(5).get_boss_opacity(), 1.0, "wartet")


func test_the_boss_cannot_be_hit_while_fading_out_or_while_only_the_circle_glows() -> void:
	assert_true(_after(9).is_boss_targetable(), "wartet")
	assert_false(_after(10).is_boss_targetable(), "Ausblenden")
	assert_false(_after(13).is_boss_targetable())
	assert_false(_after(14).is_boss_targetable(), "Bodenkreis")
	assert_false(_after(19).is_boss_targetable())
	assert_true(_after(20).is_boss_targetable(), "Ankunft")
	assert_true(_after(40).is_boss_targetable(), "Drehen")
	assert_true(_after(96).is_boss_targetable(), "vorbei")


func test_the_boss_holds_the_cast_from_the_arrival_until_the_beams_are_gone() -> void:
	assert_false(_after(19).is_holding_the_cast())
	assert_true(_after(20).is_holding_the_cast())
	assert_true(_after(60).is_holding_the_cast())
	assert_true(_after(95).is_holding_the_cast(), "Verblassen")
	assert_false(_after(96).is_holding_the_cast())


func test_the_damage_factor_for_the_boss_applies_in_the_middle_only() -> void:
	_config.boss_damage_taken_multiplier = 1.5

	assert_eq(_after(5).get_damage_taken_multiplier(), 1.0)
	assert_eq(_after(14).get_damage_taken_multiplier(), 1.0)
	assert_eq(_after(20).get_damage_taken_multiplier(), 1.5)
	assert_eq(_after(60).get_damage_taken_multiplier(), 1.5)
	assert_eq(_after(96).get_damage_taken_multiplier(), 1.0)

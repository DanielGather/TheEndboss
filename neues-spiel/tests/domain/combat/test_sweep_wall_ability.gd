extends GutTest

# Zur Feuerwand (PRD Warlock-Mechaniken, Abschnitte 3 und 10) gibt es keine Referenz in TheIdle:
# alle Tests sind neu, die Erwartung von Hand gerechnet. Ablauf, Seite und Takt; Treffer in
# test_sweep_wall_ability_hits.gd. Arena 1800 x 1013, Wand 60 breit (halbe Breite 30) mit 700 pro
# Sekunde, also 70 pro Schritt zu 100 ms. Abklingzeit 1 s: Der Zauber beginnt im 10. Schritt, die
# Vorwarnung dauert 1,2 s.

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const STEP_MS: float = 100.0

var _config: WarlockSweepWallConfig
var _far_player: CircleHitbox = CircleHitbox.create(Vector2(900.0, 506.0), 18.0)


func before_each() -> void:
	_config = WarlockSweepWallConfig.new()
	_config.cooldown_s = 1.0
	_config.starts_ready = false
	_config.enrage_second_wall = false


## Ein Generator, dessen Wurf diese Seite ergibt (gleicher Seed wie der Wurf der Fähigkeit).
func _rng_for(side: SweepWallAbility.Origin) -> RandomNumberGenerator:
	for seed_value in 100:
		var probe := RandomNumberGenerator.new()
		probe.seed = seed_value
		if SweepWallAbility.pick_origin(probe) == side:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			return rng
	assert_true(false, "kein Seed für die Seite gefunden")
	return null


func _step(
	ability: SweepWallAbility,
	rng: RandomNumberGenerator,
	can_start: bool = true,
	is_available: bool = true,
	cooldown_multiplier: float = 1.0,
	telegraph_multiplier: float = 1.0
) -> WarlockAbilityTick:
	return ability.advance(
		STEP_MS,
		_far_player,
		ARENA,
		cooldown_multiplier,
		telegraph_multiplier,
		can_start,
		is_available,
		rng
	)


func _steps(ability: SweepWallAbility, rng: RandomNumberGenerator, count: int) -> void:
	for step in count:
		_step(ability, rng)


## Eine Fähigkeit im Schritt, in dem der Zauber beginnt (die Vorwarnung läuft).
func _cast(side: SweepWallAbility.Origin) -> Array:
	var rng := _rng_for(side)
	var ability := SweepWallAbility.create(_config)
	_steps(ability, rng, 10)
	return [ability, rng]


# --- Seite ---


func test_the_origin_follows_the_roll_of_the_generator() -> void:
	var lefts := 0
	var rights := 0
	for seed_value in range(1, 41):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var twin := RandomNumberGenerator.new()
		twin.seed = seed_value
		var expected := (
			SweepWallAbility.Origin.LEFT if twin.randf() < 0.5 else SweepWallAbility.Origin.RIGHT
		)

		assert_eq(SweepWallAbility.pick_origin(rng), expected, "Seed %d" % seed_value)
		lefts += 1 if expected == SweepWallAbility.Origin.LEFT else 0
		rights += 1 if expected == SweepWallAbility.Origin.RIGHT else 0

	assert_gt(lefts, 0, "links kommt vor")
	assert_gt(rights, 0, "rechts kommt vor")


func test_the_same_seed_gives_the_same_origin_every_time() -> void:
	var first := _rng_for(SweepWallAbility.Origin.RIGHT)
	var second := _rng_for(SweepWallAbility.Origin.RIGHT)

	assert_eq(SweepWallAbility.pick_origin(first), SweepWallAbility.Origin.RIGHT)
	assert_eq(SweepWallAbility.pick_origin(second), SweepWallAbility.Origin.RIGHT)


func test_the_ability_remembers_the_origin_it_rolled() -> void:
	var left := _cast(SweepWallAbility.Origin.LEFT)
	var right := _cast(SweepWallAbility.Origin.RIGHT)

	assert_eq(left[0].get_origin(), SweepWallAbility.Origin.LEFT)
	assert_eq(right[0].get_origin(), SweepWallAbility.Origin.RIGHT)


# --- Takt und Vorwarnung ---


func test_nothing_starts_before_the_cooldown_has_passed() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)

	_steps(ability, rng, 9)

	assert_eq(ability.get_state(), SweepWallAbility.State.IDLE)
	assert_false(ability.is_active())


func test_the_cast_starts_the_telegraph_when_the_cooldown_has_passed() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	_steps(ability, rng, 9)

	var tick := _step(ability, rng)

	assert_true(tick.did_cast)
	assert_eq(ability.get_state(), SweepWallAbility.State.TELEGRAPH)
	assert_true(ability.is_active())


func test_the_telegraph_lasts_the_configured_time() -> void:
	var pair := _cast(SweepWallAbility.Origin.LEFT)
	var ability: SweepWallAbility = pair[0]

	_steps(ability, pair[1], 11)
	assert_eq(ability.get_state(), SweepWallAbility.State.TELEGRAPH, "1100 ms")

	_steps(ability, pair[1], 1)
	assert_eq(ability.get_state(), SweepWallAbility.State.SWEEPING, "1200 ms")


func test_the_telegraph_progress_runs_from_zero_to_one() -> void:
	var pair := _cast(SweepWallAbility.Origin.LEFT)
	var ability: SweepWallAbility = pair[0]
	assert_eq(ability.get_telegraph_progress(), 0.0)

	_steps(ability, pair[1], 6)

	assert_almost_eq(ability.get_telegraph_progress(), 0.5, 0.0001)


func test_the_enrage_telegraph_factor_shortens_the_warning() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	_steps(ability, rng, 9)
	_step(ability, rng, true, true, 1.0, 0.5)

	_steps(ability, rng, 5)
	assert_eq(ability.get_state(), SweepWallAbility.State.TELEGRAPH, "500 ms")

	_steps(ability, rng, 1)
	assert_eq(ability.get_state(), SweepWallAbility.State.SWEEPING, "600 ms")


func test_the_enrage_cooldown_factor_is_applied_at_the_cast() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	_steps(ability, rng, 9)

	_step(ability, rng, true, true, 0.6)

	assert_almost_eq(ability.get_ms_until_next_cast(), 600.0, 0.001)


func test_no_second_cast_starts_while_the_wall_is_active() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	var casts := 0

	# Zauber im 10. Schritt, Vorwarnung 12 Schritte, Fahrt 27 Schritte: Die Wand ist im 49. Schritt
	# weg, der nächste Zauber käme im 59.
	for step in 55:
		casts += 1 if _step(ability, rng).did_cast else 0

	assert_eq(casts, 1)


func test_the_cooldown_clock_waits_while_the_phase_does_not_release_the_wall() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)

	for step in 50:
		_step(ability, rng, true, false)

	assert_eq(ability.get_state(), SweepWallAbility.State.IDLE)
	assert_eq(ability.get_ms_until_next_cast(), 1000.0)


func test_a_blocked_start_waits_and_then_casts() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	for step in 30:
		_step(ability, rng, false)
	assert_eq(ability.get_state(), SweepWallAbility.State.IDLE)

	var tick := _step(ability, rng)

	assert_true(tick.did_cast)


func test_a_requested_cast_ignores_cooldown_and_phase_but_not_a_blocked_start() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	ability.request_cast()
	assert_false(_step(ability, rng, false, false).did_cast, "gesperrt")

	ability.request_cast()
	var tick := _step(ability, rng, true, false)

	assert_true(tick.did_cast)
	assert_eq(ability.get_state(), SweepWallAbility.State.TELEGRAPH)


func test_a_new_wall_comes_one_cooldown_after_the_last_one_is_gone() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	var has_cast := false
	var guard := 0
	while not (has_cast and ability.get_state() == SweepWallAbility.State.IDLE) and guard < 200:
		has_cast = _step(ability, rng).did_cast or has_cast
		guard += 1
	assert_lt(guard, 200, "die erste Wand ist durch")

	_steps(ability, rng, 9)
	assert_eq(ability.get_state(), SweepWallAbility.State.IDLE)

	_step(ability, rng)
	assert_eq(ability.get_state(), SweepWallAbility.State.TELEGRAPH)


# --- Sofortstart und zweite Wand der Wut ---


func test_a_wall_that_starts_ready_casts_in_the_first_step_the_phase_allows_it() -> void:
	_config.starts_ready = true
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	for step in 5:
		assert_false(_step(ability, rng, true, false).did_cast, "Phase gesperrt")

	assert_true(_step(ability, rng).did_cast)


func _run_double_wall(origin: SweepWallAbility.Origin, steps: int) -> Array:
	var rng := _rng_for(origin)
	var ability := SweepWallAbility.create(_config)
	var origins: Array[int] = []
	var casts := 0
	var gap_seen := false
	for step in steps:
		var tick := ability.advance(STEP_MS, _far_player, ARENA, 1.0, 1.0, true, true, rng, true)
		casts += 1 if tick.did_cast else 0
		gap_seen = gap_seen or ability.get_state() == SweepWallAbility.State.GAP
		if (
			ability.get_state() == SweepWallAbility.State.TELEGRAPH
			and (
				origins.is_empty() or origins[-1] != ability.get_origin() or casts > origins.size()
			)
		):
			origins.append(ability.get_origin())
	return [casts, gap_seen, origins]


func test_in_the_enrage_a_second_wall_follows_from_the_other_side_after_the_gap() -> void:
	# Wand 1: Zauber im 10. Schritt, Vorwarnung 12, Fahrt 27 Schritte (weg im 49.), dann 2,5 s Pause
	# (25 Schritte), dann Vorwarnung und Fahrt der zweiten Wand.
	_config.second_wall_gap_s = 2.5
	var result := _run_double_wall(SweepWallAbility.Origin.LEFT, 80)

	assert_eq(result[0], 2, "zwei Zauber")
	assert_true(result[1], "Pause gesehen")
	assert_eq(
		result[2], [SweepWallAbility.Origin.LEFT, SweepWallAbility.Origin.RIGHT] as Array[int]
	)


func test_the_second_wall_comes_from_the_left_when_the_first_came_from_the_right() -> void:
	var result := _run_double_wall(SweepWallAbility.Origin.RIGHT, 80)

	assert_eq(
		result[2], [SweepWallAbility.Origin.RIGHT, SweepWallAbility.Origin.LEFT] as Array[int]
	)


func test_the_gap_blocks_other_attacks() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	for step in 49:
		ability.advance(STEP_MS, _far_player, ARENA, 1.0, 1.0, true, true, rng, true)

	assert_eq(ability.get_state(), SweepWallAbility.State.GAP)
	assert_true(ability.is_active())


func test_the_second_wall_can_hit_again() -> void:
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var ability := SweepWallAbility.create(_config)
	var player := CircleHitbox.create(Vector2(900.0, 500.0), 18.0)
	var total := 0.0
	for step in 120:
		total += (
			ability
			. advance(STEP_MS, player, ARENA, 1.0, 1.0, true, true, rng, true)
			. damage_to_player
		)

	assert_eq(total, 80.0, "40 je Wand")

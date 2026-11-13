extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 3.6): der Schildträger. Ab Phase 2
# ruft der Boss 5 s nach Beginn der Phase den ersten (danach alle 35 s, in Phase 3 alle 30 s;
# höchstens 1 bzw. 2 gleichzeitig, sonst fällt der Ruf aus). 1 s lang glüht ein Bodenkreis am Rand
# (mindestens 300 von der Figur), dann steht der Ritter da (10 Leben, Radius 30) und läuft mit
# Tempo 150 zu seinem Wachpunkt: 130 vor dem Boss auf der Linie zur Figur. Mehrere stehen quer zur
# Linie nebeneinander, 64 Abstand.
#
# Boss (900, 506), Figur (900, 900): Die Linie zeigt nach unten, der Wachpunkt ist (900, 636).

const STEP_MS: float = 100.0
const BOSS: Vector2 = Vector2(900.0, 506.0)
const PLAYER: Vector2 = Vector2(900.0, 900.0)
const GUARD_POINT: Vector2 = Vector2(900.0, 636.0)


func _config() -> ShieldBearerConfig:
	return SoulShepherdFixture.gameplay_config().shield_bearer


func _ability(config: ShieldBearerConfig = null) -> ShieldBearerAbility:
	return ShieldBearerAbility.create(
		config if config != null else _config(), 10.0, TargetIds.new()
	)


func _steps(
	ability: ShieldBearerAbility,
	count: int,
	phase: BossPhase.Phase = BossPhase.Phase.TWO,
	may_spawn: bool = true,
	rng: RandomNumberGenerator = null
) -> void:
	var dice := rng if rng != null else SoulShepherdFixture.seeded()
	for step in count:
		ability.advance(
			STEP_MS,
			BOSS,
			SoulShepherdFixture.player_at(PLAYER),
			SoulShepherdFixture.ARENA_SIZE,
			phase,
			may_spawn,
			dice
		)


## Ein Ritter, der gerade aus seinem Bodenkreis getreten ist (5 s + 1 s).
func _guarding_ability() -> ShieldBearerAbility:
	var ability := _ability()
	_steps(ability, 60)
	return ability


func test_in_phase_one_no_bearer_comes() -> void:
	var ability := _ability()

	_steps(ability, 600, BossPhase.Phase.ONE)

	assert_eq(ability.get_bearers().size(), 0)


func test_the_first_bearer_is_called_after_the_first_spawn_time() -> void:
	var ability := _ability()

	_steps(ability, 49)
	assert_eq(ability.get_bearers().size(), 0)
	_steps(ability, 1)

	assert_eq(ability.get_bearers().size(), 1)
	assert_eq(ability.get_bearers()[0].state, ShieldBearer.State.SPAWNING)
	assert_true(ability.consume_spawned())
	assert_false(ability.consume_spawned(), "nur einmal")


func test_the_spawn_circle_lies_on_the_edge_far_enough_from_the_player() -> void:
	for seed_value in range(1, 31):
		var ability := _ability()
		_steps(ability, 50, BossPhase.Phase.TWO, true, SoulShepherdFixture.seeded(seed_value))

		var point := ability.get_bearers()[0].position
		var on_edge := (
			is_equal_approx(point.x, 30.0)
			or is_equal_approx(point.x, 1770.0)
			or is_equal_approx(point.y, 30.0)
			or is_equal_approx(point.y, 983.0)
		)
		assert_true(on_edge, "Seed %d: %s" % [seed_value, point])
		assert_gte(point.distance_to(PLAYER), 300.0, "Seed %d" % seed_value)


func test_while_spawning_he_is_no_target_and_no_contact() -> void:
	var ability := _ability()
	_steps(ability, 59)

	assert_eq(ability.get_targets().size(), 0)
	assert_eq(ability.get_contact_hitboxes().size(), 0)


func test_after_the_warning_he_is_a_target_and_a_contact_circle() -> void:
	var ability := _guarding_ability()

	var bearer := ability.get_bearers()[0]
	assert_eq(bearer.state, ShieldBearer.State.GUARDING)
	assert_eq(bearer.hp, 10.0)
	var targets := ability.get_targets()
	assert_eq(targets.size(), 1)
	assert_eq(targets[0].kind, CombatTarget.Kind.ADD)
	assert_eq(targets[0].target_id, bearer.id)
	assert_eq(targets[0].hitbox.radius, 30.0)
	assert_eq(ability.get_contact_hitboxes().size(), 1)
	assert_eq(ability.get_contact_hitboxes()[0].radius, 30.0)


func test_he_walks_with_his_speed_to_the_guard_point() -> void:
	var ability := _guarding_ability()
	var start := ability.get_bearers()[0].position

	_steps(ability, 1)
	var step_position := ability.get_bearers()[0].position
	assert_almost_eq(start.distance_to(step_position), 15.0, 0.001)
	assert_almost_eq(
		(step_position - start).normalized().dot((GUARD_POINT - start).normalized()), 1.0, 0.0001
	)
	_steps(ability, 200)

	assert_true(ability.get_bearers()[0].position.is_equal_approx(GUARD_POINT))


func test_two_bearers_stand_side_by_side_across_the_line() -> void:
	# Phase 3: der erste nach 5 s, der zweite 30 s später; quer zur Linie bei x 900 ± 32.
	var ability := _ability()

	_steps(ability, 360, BossPhase.Phase.THREE)
	_steps(ability, 200, BossPhase.Phase.THREE)

	var xs: Array[float] = []
	for bearer in ability.get_bearers():
		assert_almost_eq(bearer.position.y, 636.0, 0.001)
		xs.append(bearer.position.x)
	xs.sort()
	assert_eq(xs.size(), 2)
	assert_almost_eq(xs[0], 868.0, 0.001)
	assert_almost_eq(xs[1], 932.0, 0.001)


func test_at_the_maximum_the_call_is_skipped() -> void:
	# Phase 2 höchstens einer: Der Ruf nach 40 s fällt aus, der nächste kommt nach 75 s.
	var ability := _ability()
	_steps(ability, 50)
	ability.consume_spawned()

	_steps(ability, 350)
	assert_eq(ability.get_bearers().size(), 1)
	assert_false(ability.consume_spawned())
	ability.damage_bearer(ability.get_bearers()[0].id, 10.0)
	_steps(ability, 349)
	assert_eq(ability.get_bearers().size(), 0)
	_steps(ability, 1)

	assert_eq(ability.get_bearers().size(), 1)


func test_killed_bearers_are_counted_for_the_talent_tree() -> void:
	var ability := _guarding_ability()
	var bearer_id := ability.get_bearers()[0].id
	ability.damage_bearer(bearer_id, 4.0)
	assert_eq(ability.get_killed_count(), 0)

	ability.damage_bearer(bearer_id, 6.0)
	ability.consume_deaths()

	assert_eq(ability.get_killed_count(), 1)


func test_every_hit_is_a_block_and_at_zero_he_dies() -> void:
	var ability := _guarding_ability()
	var bearer_id := ability.get_bearers()[0].id

	ability.damage_bearer(bearer_id, 4.0)
	ability.damage_bearer(bearer_id + 1, 4.0)
	assert_eq(ability.get_bearers()[0].hp, 6.0)
	assert_eq(ability.consume_blocks(), [bearer_id] as Array[int])
	ability.damage_bearer(bearer_id, 6.0)

	assert_eq(ability.get_bearers().size(), 0)
	assert_eq(ability.get_targets().size(), 0)
	var deaths := ability.consume_deaths()
	assert_eq(deaths.size(), 1)
	assert_eq(deaths[0].id, bearer_id)
	assert_eq(ability.consume_deaths().size(), 0)


func test_without_calling_the_clock_stands_but_he_keeps_guarding() -> void:
	var ability := _guarding_ability()
	var start := ability.get_bearers()[0].position
	var waiting := _ability()

	_steps(ability, 10, BossPhase.Phase.TWO, false)
	_steps(waiting, 300, BossPhase.Phase.TWO, false)

	assert_ne(ability.get_bearers()[0].position, start)
	assert_eq(waiting.get_bearers().size(), 0)
	_steps(waiting, 50)
	assert_eq(waiting.get_bearers().size(), 1)


func test_switched_off_no_bearer_comes() -> void:
	var config := _config()
	config.enabled = false
	var ability := _ability(config)

	_steps(ability, 600)

	assert_eq(ability.get_bearers().size(), 0)


func test_the_life_is_the_one_given() -> void:
	var ability := ShieldBearerAbility.create(_config(), 17.0, TargetIds.new())
	_steps(ability, 60)

	assert_eq(ability.get_bearers()[0].hp, 17.0)
	assert_eq(ability.get_bearers()[0].max_hp, 17.0)

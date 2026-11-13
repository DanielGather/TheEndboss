extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 3.3): die Opferseele. Nach 12 s
# öffnet sich ein Portal am Arenarand (um den Hitbox-Radius 26 nach innen versetzt), mindestens
# 800 vom Boss; nach 1,5 s erscheint die Seele (ab jetzt ein Ziel) und fliegt mit 80 Einheiten pro
# Sekunde geradewegs zum Boss. Ab 60 Abstand ist sie angekommen. Stirbt sie vorher, kommt sie nie
# an. Die nächste Seele kommt nach dem Takt der Phase (30, 26, 24 s), nie, solange eine lebt.
#
# Arena 1800 × 1013; der Rand für Portale ist das Rechteck (26, 26) bis (1774, 987).

const ARENA_SIZE: Vector2 = SoulShepherdFixture.ARENA_SIZE
const BOSS: Vector2 = SoulShepherdFixture.START
const STEP_MS: float = 100.0


func _config() -> SacrificeSoulConfig:
	return SoulShepherdFixture.gameplay_config().sacrifice_soul


func _steps(
	ability: SacrificeSoulAbility,
	count: int,
	phase: BossPhase.Phase = BossPhase.Phase.ONE,
	boss: Vector2 = BOSS,
	rng: RandomNumberGenerator = null
) -> int:
	var dice := rng if rng != null else SoulShepherdFixture.seeded()
	var arrivals := 0
	for step in count:
		arrivals += ability.advance(STEP_MS, boss, ARENA_SIZE, phase, dice)
	return arrivals


## Eine Seele, die gerade aus dem Portal gekommen ist (12 s + 1,5 s).
func _flying_ability(config: SacrificeSoulConfig = null) -> SacrificeSoulAbility:
	var ability := SacrificeSoulAbility.create(config if config != null else _config(), 8.0)
	_steps(ability, 135)
	return ability


func _is_on_the_edge(point: Vector2) -> bool:
	return (
		is_equal_approx(point.x, 26.0)
		or is_equal_approx(point.x, 1774.0)
		or is_equal_approx(point.y, 26.0)
		or is_equal_approx(point.y, 987.0)
	)


func test_the_first_portal_opens_after_the_first_spawn_time() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 8.0)

	_steps(ability, 119)
	assert_eq(ability.get_souls().size(), 0)
	_steps(ability, 1)

	assert_eq(ability.get_souls().size(), 1)
	assert_eq(ability.get_souls()[0].state, SacrificeSoul.State.PORTAL)
	assert_true(ability.has_soul())


func test_the_portal_lies_on_the_edge_far_enough_from_the_boss() -> void:
	for seed_value in range(1, 41):
		var ability := SacrificeSoulAbility.create(_config(), 8.0)
		_steps(ability, 120, BossPhase.Phase.ONE, BOSS, SoulShepherdFixture.seeded(seed_value))

		var point := ability.get_souls()[0].position
		assert_true(_is_on_the_edge(point), "Seed %d: %s" % [seed_value, point])
		assert_gte(point.distance_to(BOSS), 800.0, "Seed %d" % seed_value)


func test_without_a_far_enough_edge_point_the_farthest_corner_is_used() -> void:
	var config := _config()
	config.min_spawn_distance = 5000.0
	var ability := SacrificeSoulAbility.create(config, 8.0)

	_steps(ability, 120, BossPhase.Phase.ONE, Vector2(300.0, 200.0))

	assert_eq(ability.get_souls()[0].position, Vector2(1774.0, 987.0))


func test_the_portal_lasts_its_time_and_is_no_target() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 8.0)
	_steps(ability, 120)

	_steps(ability, 14)
	assert_eq(ability.get_souls()[0].state, SacrificeSoul.State.PORTAL)
	assert_eq(ability.get_targets().size(), 0)
	_steps(ability, 1)

	var targets := ability.get_targets()
	assert_eq(ability.get_souls()[0].state, SacrificeSoul.State.FLYING)
	assert_eq(targets.size(), 1)
	assert_eq(targets[0].kind, CombatTarget.Kind.ADD)
	assert_eq(targets[0].hitbox.radius, 26.0)
	assert_eq(targets[0].target_id, ability.get_souls()[0].id)


func test_the_soul_flies_straight_to_the_boss_at_its_speed() -> void:
	var ability := _flying_ability()
	var start := ability.get_souls()[0].position

	_steps(ability, 1)

	var moved := ability.get_souls()[0].position
	assert_almost_eq(start.distance_to(moved), 8.0, 0.001)
	assert_almost_eq(start.distance_to(BOSS) - moved.distance_to(BOSS), 8.0, 0.001)


func test_the_soul_arrives_at_sixty_and_is_gone() -> void:
	# Mindestens (800 − 60) / 80 = 9,25 s Flug.
	var ability := _flying_ability()

	assert_eq(_steps(ability, 92), 0)
	var arrivals := _steps(ability, 120)

	assert_eq(arrivals, 1)
	assert_eq(ability.get_souls().size(), 0)
	assert_eq(ability.consume_arrivals().size(), 1)
	assert_eq(ability.consume_arrivals().size(), 0)


func test_the_soul_arrives_in_the_step_it_comes_within_sixty() -> void:
	# 8 Einheiten je Schritt: angekommen im Schritt, in dem der Abstand auf höchstens 60 fällt.
	var ability := _flying_ability()
	var start_distance := ability.get_souls()[0].position.distance_to(BOSS)
	var steps_to_arrive := ceili((start_distance - 60.0) / 8.0)

	assert_eq(_steps(ability, steps_to_arrive - 1), 0)
	assert_eq(_steps(ability, 1), 1)


func test_a_killed_soul_never_arrives() -> void:
	var ability := _flying_ability()
	var soul := ability.get_souls()[0]

	ability.damage_soul(soul.id, 8.0)

	assert_eq(ability.get_souls().size(), 0)
	assert_eq(ability.consume_deaths(), [soul.position] as Array[Vector2])
	assert_eq(_steps(ability, 150), 0)


func test_killed_souls_are_counted_for_the_talent_tree_once_each() -> void:
	var ability := _flying_ability()
	var soul := ability.get_souls()[0]
	assert_eq(ability.get_killed_count(), 0)

	ability.damage_soul(soul.id, 8.0)
	ability.consume_deaths()
	ability.damage_soul(soul.id, 8.0)

	assert_eq(ability.get_killed_count(), 1, "gezählt bleibt, auch nach consume_deaths")


func test_damage_below_its_life_only_hurts_the_soul() -> void:
	var ability := _flying_ability()
	var soul := ability.get_souls()[0]

	ability.damage_soul(soul.id, 5.0)
	ability.damage_soul(soul.id + 100, 5.0)

	assert_eq(ability.get_souls()[0].hp, 3.0)
	assert_eq(ability.consume_deaths().size(), 0)


func test_the_soul_has_the_life_it_was_given() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 13.6)

	_steps(ability, 120)

	assert_eq(ability.get_souls()[0].max_hp, 13.6)
	assert_eq(ability.get_souls()[0].hp, 13.6)


func test_the_next_soul_follows_the_cooldown_of_the_phase() -> void:
	# Phase 3: 24 s nach dem ersten Portal (bei 12 s) das nächste, also nach 36 s.
	var ability := SacrificeSoulAbility.create(_config(), 8.0)
	_steps(ability, 135, BossPhase.Phase.THREE)
	ability.damage_soul(ability.get_souls()[0].id, 8.0)

	_steps(ability, 224, BossPhase.Phase.THREE)
	assert_eq(ability.get_souls().size(), 0)
	_steps(ability, 1, BossPhase.Phase.THREE)
	assert_eq(ability.get_souls().size(), 1)


func test_no_new_soul_comes_while_one_lives() -> void:
	var config := _config()
	config.cooldown_s_by_phase = [1.0, 1.0, 1.0] as Array[float]
	var ability := _flying_ability(config)

	_steps(ability, 50)

	assert_eq(ability.get_souls().size(), 1)


func test_a_switched_off_soul_never_comes() -> void:
	var config := _config()
	config.enabled = false
	var ability := SacrificeSoulAbility.create(config, 8.0)

	_steps(ability, 400)

	assert_false(ability.has_soul())

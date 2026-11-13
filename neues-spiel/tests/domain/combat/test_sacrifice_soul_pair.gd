extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 3.3): das Seelen-Paar. In Phase 3
# öffnet sich 5 s nach dem ersten Portal (bei 12 s) ein zweites, auch wenn die erste Seele lebt,
# gegenüber: am ersten an der Arenamitte gespiegelt. Läge dieser Punkt näher als 800 am Boss, nimmt
# die Seele wie sonst einen zufälligen Randpunkt. Beginnt eine Ernte, verfällt das zweite Portal.
# Ruft der Boss nichts mehr (Berserker), öffnet sich kein Portal.
#
# Arena 1800 × 1013; der Boss steht genau in der Mitte, dort ist der Spiegelpunkt so weit von ihm
# entfernt wie das erste Portal.

const ARENA_SIZE: Vector2 = SoulShepherdFixture.ARENA_SIZE
const CENTER: Vector2 = Vector2(900.0, 506.5)
const STEP_MS: float = 100.0

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = SoulShepherdFixture.seeded()


func _config() -> SacrificeSoulConfig:
	return SoulShepherdFixture.gameplay_config().sacrifice_soul


func _steps(
	ability: SacrificeSoulAbility,
	count: int,
	phase: BossPhase.Phase = BossPhase.Phase.THREE,
	boss: Vector2 = CENTER,
	may_spawn: bool = true
) -> void:
	for step in count:
		ability.advance(STEP_MS, boss, ARENA_SIZE, phase, _rng, may_spawn)


func test_in_phase_three_a_second_portal_opens_opposite_five_seconds_later() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 8.0)
	_steps(ability, 120)
	var first := ability.get_souls()[0].position

	_steps(ability, 49)
	assert_eq(ability.get_souls().size(), 1)
	_steps(ability, 1)

	var souls := ability.get_souls()
	assert_eq(souls.size(), 2)
	assert_eq(souls[1].state, SacrificeSoul.State.PORTAL)
	assert_almost_eq(souls[1].position, ARENA_SIZE - first, Vector2(0.0001, 0.0001))


func test_the_pair_comes_even_if_the_first_soul_is_dead() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 8.0)
	_steps(ability, 135)
	ability.damage_soul(ability.get_souls()[0].id, 8.0)

	_steps(ability, 35)

	assert_eq(ability.get_souls().size(), 1)


func test_too_close_to_the_boss_the_pair_takes_a_far_edge_point() -> void:
	# Der Boss steht nahe der Ecke links oben: Das erste Portal liegt weit rechts unten, sein
	# Spiegelpunkt nahe am Boss.
	var boss := Vector2(400.0, 300.0)
	for seed_value in range(1, 21):
		_rng = SoulShepherdFixture.seeded(seed_value)
		var ability := SacrificeSoulAbility.create(_config(), 8.0)
		_steps(ability, 170, BossPhase.Phase.THREE, boss)

		var second := ability.get_souls()[1].position
		assert_gte(second.distance_to(boss), 800.0, "Seed %d: %s" % [seed_value, second])


func test_outside_phase_three_no_pair_comes() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 8.0)

	_steps(ability, 170, BossPhase.Phase.TWO)

	assert_eq(ability.get_souls().size(), 1)


func test_a_switched_off_pair_never_comes() -> void:
	var config := _config()
	config.pair_in_phase_three = false
	var ability := SacrificeSoulAbility.create(config, 8.0)

	_steps(ability, 170)

	assert_eq(ability.get_souls().size(), 1)


func test_dissolving_the_souls_drops_the_waiting_pair() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 8.0)
	_steps(ability, 140)

	ability.dissolve_all()
	_steps(ability, 40)

	assert_eq(ability.get_souls().size(), 0)


func test_without_calling_no_portal_opens_but_souls_still_fly() -> void:
	var ability := SacrificeSoulAbility.create(_config(), 8.0)
	_steps(ability, 140)
	var soul := ability.get_souls()[0]
	var start := soul.position

	_steps(ability, 300, BossPhase.Phase.THREE, CENTER, false)

	assert_ne(soul.position, start)
	assert_eq(ability.get_souls().size(), 0, "die erste ist angekommen, das Paar kam nicht")

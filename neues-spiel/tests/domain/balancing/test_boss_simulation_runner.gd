extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 2): Der echte `WarlockBossState` läuft headless in festen
# Schritten mit Zufall aus festem Seed, gegen eine Figur aus Endwerten. Gleicher Seed, gleiches
# Ergebnis; das Ausweichen würfelt der `DodgeHitFilter` mit den Chancen der Annahmen.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()
	_content.simulation = _content.simulation.duplicate() as SimulationAssumptionsConfig


## Eine Figur mit den Grundwerten, Angriffsschaden auf diesen Wert gesetzt.
func _fighter(attack_damage: float = 1.0) -> SimulatedFighter:
	var stats := CharacterStats.compute_final_stats([], {}, _content)
	stats.attack_damage.total = attack_damage
	return SimulatedFighter.create(stats)


func _run(fighter: SimulatedFighter, run_seed: int, tier: int = 1) -> SimulationRunResult:
	return BossSimulationRunner.run_boss("warlock", tier, fighter, _content, run_seed)


func test_the_same_seed_gives_the_same_fight() -> void:
	var first := _run(_fighter(), 7)
	var second := _run(_fighter(), 7)

	assert_eq(first.is_victory, second.is_victory)
	assert_eq(first.fight_time_s, second.fight_time_s)
	assert_eq(first.remaining_hp_fraction, second.remaining_hp_fraction)
	assert_eq(first.misses, second.misses)
	assert_eq(first.hits_taken, second.hits_taken)


func test_another_seed_gives_another_fight() -> void:
	var times: Dictionary[float, bool] = {}
	for run_seed in 4:
		times[_run(_fighter(), run_seed).fight_time_s] = true

	assert_gt(times.size(), 1)


func test_a_fresh_figure_loses_against_the_warlock() -> void:
	var result := _run(_fighter(), 1)

	assert_false(result.is_victory)
	assert_false(result.is_timed_out)
	assert_eq(result.remaining_hp_fraction, 0.0)
	assert_gt(result.hits_taken.get(CombatMechanic.Kind.ARCANE_ORB, 0), 0)


func test_a_figure_that_dodges_everything_and_hits_hard_wins_without_a_scratch() -> void:
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		_content.simulation.set(_dodge_property(kind), 1.0)

	var result := _run(_fighter(50.0), 1)

	assert_true(result.is_victory)
	assert_eq(result.remaining_hp_fraction, 1.0)
	assert_eq(result.hits_taken, {} as Dictionary[CombatMechanic.Kind, int])
	assert_lt(result.fight_time_s, 60.0)


func test_the_fight_ends_at_the_time_limit() -> void:
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		_content.simulation.set(_dodge_property(kind), 1.0)
	_content.simulation.time_limit_s = 5.0

	var result := _run(_fighter(), 1)

	assert_true(result.is_timed_out)
	assert_false(result.is_victory)
	assert_almost_eq(result.fight_time_s, 5.0, 0.051)


func test_an_unknown_boss_cannot_be_simulated() -> void:
	assert_null(BossSimulationRunner.run_boss("gibt_es_nicht", 1, _fighter(), _content, 1))


func test_the_dodge_filter_lets_through_or_dodges_by_chance() -> void:
	var assumptions := _content.simulation
	assumptions.arcane_orb_dodge_chance = 1.0
	assumptions.rotating_beams_dodge_chance = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var blinks: Array[int] = [0]
	var dodge_filter := DodgeHitFilter.create(
		assumptions, rng, func() -> bool: return true, func() -> void: blinks[0] += 1
	)

	assert_eq(dodge_filter.filter(CombatMechanic.Kind.ARCANE_ORB, 15.0), 0.0)
	assert_eq(dodge_filter.filter(CombatMechanic.Kind.ROTATING_BEAMS, 20.0), 20.0)
	assert_eq(
		dodge_filter.dodges,
		{CombatMechanic.Kind.ARCANE_ORB: 1} as Dictionary[CombatMechanic.Kind, int]
	)
	assert_eq(
		dodge_filter.hits,
		{CombatMechanic.Kind.ROTATING_BEAMS: 1} as Dictionary[CombatMechanic.Kind, int]
	)
	assert_eq(blinks[0], 0, "einer Kugel weicht die Figur zu Fuß aus")


func test_dodging_the_fire_wall_uses_blink_when_it_is_ready() -> void:
	_content.simulation.fire_wall_dodge_chance = 1.0
	var rng := RandomNumberGenerator.new()
	var blinks: Array[int] = [0]
	var dodge_filter := DodgeHitFilter.create(
		_content.simulation, rng, func() -> bool: return true, func() -> void: blinks[0] += 1
	)

	assert_eq(dodge_filter.filter(CombatMechanic.Kind.FIRE_WALL, 40.0), 0.0)
	assert_eq(blinks[0], 1)


func _dodge_property(kind: CombatMechanic.Kind) -> String:
	return CombatMechanic.Kind.keys()[kind].to_lower() + "_dodge_chance"

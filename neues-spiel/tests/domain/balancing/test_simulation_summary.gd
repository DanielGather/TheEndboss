extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 4): Die Auswertung vieler Kämpfe, von Hand nachgerechnet:
# Erfolgsquote, Median, Mittelwert und 10./90. Perzentil der Kampfdauer, Median des Restlebens bei
# Sieg, mittlere Treffer je Mechanik und Fehlschüsse.


func _result(
	victory: bool,
	time_s: float,
	hp: float,
	orb_hits: int = 0,
	misses: int = 0,
	timed_out: bool = false
) -> SimulationRunResult:
	var hits: Dictionary[CombatMechanic.Kind, int] = {}
	if orb_hits > 0:
		hits[CombatMechanic.Kind.ARCANE_ORB] = orb_hits
	return SimulationRunResult.create(
		victory, timed_out, time_s, hp, hits, {} as Dictionary[CombatMechanic.Kind, int], misses
	)


func test_known_results_give_the_hand_computed_summary() -> void:
	# Dauer 10, 20, 30, 40, 100: Median 30, Mittelwert 40, 10. Perzentil 10, 90. Perzentil 100.
	# Siege mit 0,5, 0,9 und 0,2 Leben: Median 0,5. Kugeltreffer 2 + 4 = 6 in 5 Kämpfen: 1,2.
	var results: Array[SimulationRunResult] = [
		_result(true, 30.0, 0.5, 2, 1),
		_result(false, 10.0, 0.0, 4, 3),
		_result(true, 20.0, 0.9),
		_result(false, 100.0, 0.3, 0, 0, true),
		_result(true, 40.0, 0.2, 0, 1),
	]

	var summary := SimulationSummary.from_results(results)

	assert_eq(summary.run_count, 5)
	assert_almost_eq(summary.success_rate, 0.6, 0.0001)
	assert_almost_eq(summary.timeout_rate, 0.2, 0.0001)
	assert_eq(summary.median_fight_time_s, 30.0)
	assert_almost_eq(summary.mean_fight_time_s, 40.0, 0.0001)
	assert_eq(summary.fight_time_p10_s, 10.0)
	assert_eq(summary.fight_time_p90_s, 100.0)
	assert_eq(summary.median_remaining_hp_at_victory, 0.5)
	assert_eq(summary.median_time_at_defeat_s, 55.0, "Niederlagen nach 10 und 100 s")
	assert_almost_eq(summary.mean_hits_taken[CombatMechanic.Kind.ARCANE_ORB], 1.2, 0.0001)
	assert_almost_eq(summary.mean_misses, 1.0, 0.0001)


func test_the_median_of_an_even_count_is_the_mean_of_the_middle_two() -> void:
	assert_eq(SimulationSummary.median([4.0, 1.0, 3.0, 2.0] as Array[float]), 2.5)
	assert_eq(SimulationSummary.median([] as Array[float]), 0.0)


func test_without_a_victory_the_remaining_life_is_zero() -> void:
	var results: Array[SimulationRunResult] = [_result(false, 12.0, 0.0), _result(false, 14.0, 0.0)]

	var summary := SimulationSummary.from_results(results)

	assert_eq(summary.success_rate, 0.0)
	assert_eq(summary.median_remaining_hp_at_victory, 0.0)
	assert_eq(summary.median_fight_time_s, 13.0)
	assert_eq(summary.median_time_at_defeat_s, 13.0)


func test_no_results_give_an_empty_summary() -> void:
	var summary := SimulationSummary.from_results([] as Array[SimulationRunResult])

	assert_eq(summary.run_count, 0)
	assert_eq(summary.success_rate, 0.0)


func test_run_many_simulates_with_consecutive_seeds() -> void:
	var content := SaveFixture.load_content()
	var stats := CharacterStats.compute_final_stats([], {}, content)
	var fighter := SimulatedFighter.create(stats)

	var summary := BossSimulationRunner.run_many("warlock", 1, fighter, content, 3, 10)

	assert_eq(summary.run_count, 3)
	var single := BossSimulationRunner.run_boss("warlock", 1, fighter, content, 10)
	var only_first := BossSimulationRunner.run_many("warlock", 1, fighter, content, 1, 10)
	assert_eq(only_first.median_fight_time_s, single.fight_time_s)

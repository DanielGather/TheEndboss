extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 9.2, Etappe 9): Die Simulation meldet den ausgeteilten Schaden,
# damit sich der Schaden pro Sekunde mit und ohne Rune vergleichen lässt
# (`tools/measure_runes.gd`).

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()
	_content.simulation = _content.simulation.duplicate() as SimulationAssumptionsConfig


func _fighter(attack_damage: float) -> SimulatedFighter:
	var stats := CharacterStats.compute_final_stats([], {}, _content)
	stats.attack_damage.total = attack_damage
	stats.max_hp.total = 100000.0
	return SimulatedFighter.create(stats)


func _result(time_s: float, damage: float) -> SimulationRunResult:
	var result := SimulationRunResult.create(
		true,
		false,
		time_s,
		1.0,
		{} as Dictionary[CombatMechanic.Kind, int],
		{} as Dictionary[CombatMechanic.Kind, int],
		0
	)
	result.damage_dealt = damage
	return result


func test_a_boss_fight_reports_the_damage_dealt() -> void:
	var weak := BossSimulationRunner.run_boss("warlock", 1, _fighter(1.0), _content, 3)
	var strong := BossSimulationRunner.run_boss("warlock", 1, _fighter(2.0), _content, 3)

	assert_gt(weak.damage_dealt, 0.0)
	assert_gt(strong.get_damage_per_second(), weak.get_damage_per_second() * 1.5)


func test_a_dungeon_run_reports_the_damage_dealt() -> void:
	var result := DungeonSimulationRunner.run_dungeon("crypt", 1, _fighter(3.0), _content, 2)

	assert_gt(result.damage_dealt, 0.0)
	assert_almost_eq(
		result.get_damage_per_second(), result.damage_dealt / result.fight_time_s, 0.0001
	)


func test_a_figure_that_takes_no_cards_stays_at_level_one() -> void:
	# Für Messungen: ohne Level-up-Karten entscheidet nur, was die Figur mitbringt.
	var fighter := _fighter(3.0)
	fighter.takes_cards = false
	var dungeon := _content.dungeon.get_dungeon("crypt")
	var simulation := DungeonRunSimulation.create(dungeon, 1, fighter, _content, 2)

	simulation.run()

	assert_eq(simulation.get_run().get_leveling().get_chosen_upgrade_ids().size(), 0)


func test_the_summary_divides_all_damage_by_all_time() -> void:
	# 100 Schaden in 10 s und 500 in 40 s: 600 / 50 = 12 je Sekunde (nicht das Mittel aus 10 und
	# 12,5).
	var results: Array[SimulationRunResult] = [_result(10.0, 100.0), _result(40.0, 500.0)]

	assert_almost_eq(SimulationSummary.from_results(results).damage_per_second, 12.0, 0.0001)
	assert_eq(_result(0.0, 5.0).get_damage_per_second(), 0.0, "ohne Zeit kein Wert")

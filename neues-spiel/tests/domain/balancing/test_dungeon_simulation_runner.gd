extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 5): Ein Dungeon-Lauf läuft headless mit dem echten Lauf
# (Spawner, Horde, Feuerball, Level-up), mit festem Seed reproduzierbar. Die Krypta läuft hier nur
# kurz (eigene Endbedingung), damit die Tests schnell bleiben.

const ASSUMPTIONS_PATH: String = "res://src/config/balancing/simulation_assumptions.tres"

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()
	_content.simulation = _content.simulation.duplicate() as SimulationAssumptionsConfig
	_content.dungeon = _content.dungeon.duplicate() as DungeonContent
	var crypt := _content.dungeon.get_dungeon("crypt").duplicate() as DungeonDef
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 20.0
	crypt.end_condition = timer
	_content.dungeon.dungeons = [crypt] as Array[DungeonDef]


func _figure(figure_name: String) -> SimulatedFighter:
	for figure: ReferenceCharacterDef in _content.balancing.reference_characters:
		if figure.display_name == figure_name:
			return SimulatedFighter.from_figure(figure, _content)
	return null


func test_a_strong_figure_survives_the_short_crypt_reproducibly() -> void:
	var fighter := _figure("Endgear")

	var first := DungeonSimulationRunner.run_dungeon("crypt", 1, fighter, _content, 7)
	var second := DungeonSimulationRunner.run_dungeon("crypt", 1, fighter, _content, 7)

	assert_true(first.is_victory)
	assert_false(first.is_timed_out)
	assert_almost_eq(first.fight_time_s, 20.0, 0.1)
	assert_eq(first.remaining_hp_fraction, second.remaining_hp_fraction)
	assert_eq(first.hits_taken, second.hits_taken)
	assert_eq(first.dodges, second.dodges)


func test_without_dodging_a_fragile_figure_dies_before_the_end() -> void:
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		_content.simulation.set(CombatMechanic.Kind.keys()[kind].to_lower() + "_dodge_chance", 0.0)
	var stats := CharacterStats.compute_final_stats([], {}, _content)
	stats.max_hp.base = 1.0
	stats.max_hp.total = 1.0

	var result := DungeonSimulationRunner.run_dungeon(
		"crypt", 4, SimulatedFighter.create(stats), _content, 3
	)

	assert_false(result.is_victory)
	assert_lt(result.fight_time_s, 20.0)
	assert_eq(result.remaining_hp_fraction, 0.0)


func test_the_figure_levels_up_and_takes_random_cards() -> void:
	var crypt := _content.dungeon.get_dungeon("crypt")
	var simulation := DungeonRunSimulation.create(crypt, 1, _figure("Endgear"), _content, 11)

	simulation.run()

	var leveling := simulation.get_run().get_leveling()
	assert_gt(leveling.get_level(), 1, "EXP der Kills eingesammelt")
	assert_eq(leveling.get_chosen_upgrade_ids().size(), leveling.get_level() - 1)
	assert_gt(simulation.get_run().get_kills(), 0)


func test_the_dungeon_reports_the_hits_of_its_enemies() -> void:
	var result := DungeonSimulationRunner.run_dungeon("crypt", 2, _figure("Kein Gear"), _content, 5)

	var reported := result.hits_taken.keys() + result.dodges.keys()
	assert_true(reported.has(CombatMechanic.Kind.ENEMY_MELEE), "Schläge der Skelette")


func test_an_unknown_dungeon_or_tier_gives_no_result() -> void:
	var fighter := _figure("Kein Gear")

	assert_null(DungeonSimulationRunner.run_dungeon("nowhere", 1, fighter, _content, 1))
	# Die Krypta hat keine höchste Stufe mehr (Wunsch von Daniel vom 21.11.2026): unbekannt ist nur
	# eine Stufe unter der ersten.
	assert_null(DungeonSimulationRunner.run_dungeon("crypt", 0, fighter, _content, 1))


func test_run_many_simulates_with_consecutive_seeds() -> void:
	var fighter := _figure("Endgear")

	var summary := DungeonSimulationRunner.run_many("crypt", 1, fighter, _content, 2, 4)

	assert_eq(summary.run_count, 2)
	assert_eq(summary.success_rate, 1.0)


func test_the_talents_of_a_figure_reach_the_dungeon_but_not_the_boss() -> void:
	var fighter := _figure("Endgear")

	assert_false(fighter.talent_node_ids.is_empty())
	assert_false(fighter.talent_effects.is_empty())
	var mastery := fighter.get_fireball_mastery_effects()
	# Vom Passivbaum nur, was zur Fertigkeit des Stabs passt (kein „Schaden mit Flächen“).
	assert_eq(mastery.size(), fighter.talent_effects.size() + fighter.get_boss_effects().size())
	assert_lte(fighter.get_boss_effects().size(), fighter.passive_effects.size())


# Daniel (19.11.2026): „Die Figur soll sich bewegen.“ Sie läuft vor den Gegnern weg.
# Mit der Figur ohne Ausrüstung: Seit Stab und Runen (PRD Stäbe/Runen/Passivbaum 9.3) lässt Endgear
# in diesem Lauf keinen Gegner mehr an sich heran und bleibt stehen.
func test_the_figure_runs_from_the_enemies() -> void:
	var crypt := _content.dungeon.get_dungeon("crypt")
	var simulation := DungeonRunSimulation.create(crypt, 1, _figure("Kein Gear"), _content, 11)

	simulation.run()

	assert_ne(simulation.get_position(), _content.dungeon.dungeon_config.player_start)

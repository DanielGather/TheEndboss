extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 9, Regel-Test): Jeder Boss der Begegnungen und jeder
# Dungeon muss sich simulieren lassen (LEITFADEN_Neuer_Boss.md, Checkliste Punkt 10). Ein neuer
# Boss ohne `Simulated<Boss>`-Hülle in `BossSimulationRunner.create_boss` macht diesen Test rot.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func test_every_boss_and_dungeon_can_be_simulated() -> void:
	var fighter := SimulatedFighter.create(CharacterStats.compute_final_stats([], {}, _content))

	for encounter in _content.boss_encounters:
		var boss := BossSimulationRunner.create_boss(
			encounter.boss_id, BossTierModifiers.neutral(), fighter, _content
		)
		assert_not_null(boss, "Boss ohne Simulation: %s" % encounter.boss_id)
	for dungeon in _content.dungeon.get_dungeons_sorted():
		var simulation := DungeonRunSimulation.create(
			dungeon, dungeon.min_tier, fighter, _content, 1
		)
		assert_not_null(simulation, "Dungeon ohne Simulation: %s" % dungeon.id)

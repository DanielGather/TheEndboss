extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 7): Die Spalten der Simulations-Tabelle folgen der
# Balancing-Leiter (Dungeons mit ihren Stufen, dann die Bosse), kennen ihre Zahl an Läufen und
# lassen einen Durchlauf im richtigen Runner laufen.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func test_the_columns_follow_the_ladder() -> void:
	var columns := SimulationColumn.build_all(_content)
	var ladder_cells := LadderRow.build_all(_content)[0].cells

	assert_eq(columns.size(), ladder_cells.size())
	for column_index in columns.size():
		assert_eq(columns[column_index].display_name, ladder_cells[column_index].content_name)
	assert_eq(columns[0].kind, SimulationColumn.Kind.DUNGEON)
	assert_eq(columns[0].content_id, "crypt")
	assert_eq(columns[4].content_id, "graveyard")
	assert_eq(columns[8].kind, SimulationColumn.Kind.BOSS)
	assert_eq(columns[8].content_id, "warlock")
	assert_eq(columns[8].tier, 1)


func test_bosses_and_dungeons_have_their_own_number_of_runs() -> void:
	var assumptions := _content.simulation
	var dungeon := SimulationColumn.create(SimulationColumn.Kind.DUNGEON, "crypt", 1, "Krypta 1")
	var boss := SimulationColumn.create(SimulationColumn.Kind.BOSS, "warlock", 1, "Warlock 1")

	assert_eq(dungeon.get_runs_per_cell(assumptions), assumptions.dungeon_runs_per_cell)
	assert_eq(boss.get_runs_per_cell(assumptions), assumptions.runs_per_cell)


func test_a_run_goes_to_the_runner_of_its_column() -> void:
	var fighter := SimulatedFighter.create(CharacterStats.compute_final_stats([], {}, _content))
	var boss := SimulationColumn.create(SimulationColumn.Kind.BOSS, "deathknight", 1, "")
	var dungeon := SimulationColumn.create(SimulationColumn.Kind.DUNGEON, "crypt", 1, "")

	var boss_result := boss.run_once(fighter, _content, 3)
	var dungeon_result := dungeon.run_once(fighter, _content, 3)

	var expected_boss := BossSimulationRunner.run_boss("deathknight", 1, fighter, _content, 3)
	assert_eq(boss_result.fight_time_s, expected_boss.fight_time_s)
	var expected_dungeon := DungeonSimulationRunner.run_dungeon("crypt", 1, fighter, _content, 3)
	assert_eq(dungeon_result.fight_time_s, expected_dungeon.fight_time_s)

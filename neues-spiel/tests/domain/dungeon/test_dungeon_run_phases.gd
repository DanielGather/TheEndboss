extends GutTest

# Neu in 8c (die Referenz hat keine Tests zu DungeonWorld.ts/DungeonScreen.tsx): die Phase "bereit"
# vor dem Start (der `DungeonStartScreen` der Referenz, Phase `idle` in dungeonRunSlice.ts), das
# Ergebnis genau einmal (`take_result`: darauf bucht die Welt, ohne eigenen Merker) und kein
# Aufgeben nach dem Tod. Config aus `DungeonConfigFixture`, Todesverzögerung 1200 ms.

var _config: DungeonConfig
var _dungeon: DungeonDef


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_dungeon = DungeonConfigFixture.build_dungeon()


func _run() -> DungeonRun:
	var run := DungeonRun.create(_config, _dungeon, 1200.0)
	run.start()
	return run


func test_start_begins_the_run_once() -> void:
	var run := DungeonRun.create(_config, _dungeon, 1200.0)

	assert_true(run.start())
	assert_eq(run.get_phase(), DungeonRun.Phase.RUNNING)
	assert_true(run.is_running())
	assert_false(run.start(), "läuft schon")


func test_a_ready_run_lets_no_time_pass_and_neither_dies_nor_ends() -> void:
	var run := DungeonRun.create(_config, _dungeon, 1200.0)
	run.advance_time(61000.0)

	assert_eq(run.get_elapsed_seconds(), 0.0)
	assert_false(run.check_end(0))
	assert_false(run.report_death())
	assert_false(run.forfeit())
	assert_eq(run.get_phase(), DungeonRun.Phase.READY)


func test_an_ended_run_cannot_start_again() -> void:
	var run := _run()
	run.forfeit()

	assert_false(run.start())
	assert_eq(run.get_phase(), DungeonRun.Phase.ENDED)


func test_giving_up_after_the_death_is_not_possible() -> void:
	var run := _run()
	run.report_death()

	assert_false(run.forfeit())
	assert_eq(run.get_phase(), DungeonRun.Phase.DYING, "der Tod läuft weiter")
	assert_eq(run.get_ending(), DungeonRun.Ending.NONE)


func test_the_result_is_taken_exactly_once_after_the_end() -> void:
	var run := _run()
	run.collect_loot("raw_ore_copper", 2)
	assert_null(run.take_result(), "läuft noch")
	run.forfeit()

	var result := run.take_result()

	assert_not_null(result)
	assert_eq(result.loot, {"raw_ore_copper": 2} as Dictionary[String, int])
	assert_null(run.take_result(), "schon genommen")


func test_no_result_while_dying_only_after_the_delay() -> void:
	var run := _run()
	run.report_death()
	assert_null(run.take_result())

	run.advance_death(1200.0)

	assert_not_null(run.take_result())
	assert_null(run.take_result())


func test_a_ready_run_has_no_result() -> void:
	assert_null(DungeonRun.create(_config, _dungeon, 1200.0).take_result())


func test_stacked_level_ups_name_their_own_level_one_by_one() -> void:
	# 10 + 15 = 25: Level 3 mit zwei gestauten Level-ups; das erste gehört zu Level 2.
	var leveling := _run().get_leveling()
	leveling.gain_xp(25)
	assert_eq(leveling.get_pending_level_up_count(), 2)

	leveling.take_pending_level_up()
	assert_eq(leveling.get_offered_level(), 2)
	leveling.take_pending_level_up()

	assert_eq(leveling.get_offered_level(), 3)
	assert_eq(leveling.get_pending_level_up_count(), 0)

extends GutTest

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts): der Zustand eines Laufs aus `update`,
# `gainXp`, `resolvePendingLevelUps`, `chooseUpgrade`, `checkEndCondition`, `beginDeath`,
# `updateDeathSequence`, `forfeit` und `finish`. Config aus `DungeonConfigFixture`: EXP-Schwellen
# 10, 15, 22; Ende "alle besiegt" ab 60 s. Todesverzögerung 1200 ms. Die Phase "bereit" und das
# Ergebnis genau einmal prüft `test_dungeon_run_phases.gd`.

var _config: DungeonConfig
var _dungeon: DungeonDef


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_dungeon = DungeonConfigFixture.build_dungeon()


## Ein gestarteter Lauf (die meisten Tests).
func _run() -> DungeonRun:
	var run := DungeonRun.create(_config, _dungeon, 1200.0)
	run.start()
	return run


func test_a_new_run_is_ready_at_level_one_with_nothing_yet() -> void:
	var run := DungeonRun.create(_config, _dungeon, 1200.0)

	assert_eq(run.get_phase(), DungeonRun.Phase.READY)
	assert_false(run.is_running())
	assert_eq(run.get_ending(), DungeonRun.Ending.NONE)
	assert_eq(run.get_leveling().get_level(), 1)
	assert_eq(run.get_leveling().get_xp(), 0)
	assert_eq(run.get_leveling().get_xp_threshold(), 10)
	assert_eq(run.get_kills(), 0)
	assert_eq(run.get_damage_dealt(), 0.0)
	assert_eq(run.get_loot(), {} as Dictionary[String, int])
	assert_eq(run.get_elapsed_seconds(), 0.0)


func test_time_passes_and_the_wave_follows() -> void:
	var run := _run()
	assert_eq(run.get_wave_number(), 1)
	run.advance_time(10000.0)
	assert_eq(run.get_wave_number(), 1, "10 s")

	run.advance_time(20000.0)

	assert_eq(run.get_elapsed_seconds(), 30.0)
	assert_eq(run.get_wave_number(), 2)


func test_xp_below_the_threshold_raises_no_level() -> void:
	var run := _run()

	assert_eq(run.get_leveling().gain_xp(9), 0)
	assert_eq(run.get_leveling().get_xp(), 9)
	assert_false(run.get_leveling().has_pending_level_up())


func test_reaching_the_threshold_raises_the_level_and_keeps_the_rest() -> void:
	var run := _run()

	assert_eq(run.get_leveling().gain_xp(12), 1)
	assert_eq(run.get_leveling().get_level(), 2)
	assert_eq(run.get_leveling().get_xp(), 2)
	assert_eq(run.get_leveling().get_xp_threshold(), 15)
	assert_true(run.get_leveling().has_pending_level_up())


func test_much_xp_at_once_gives_every_level_its_own_level_up() -> void:
	# 10 + 15 + 22 = 47: drei Level, 3 übrig; danach bleibt die letzte Schwelle (22).
	var run := _run()

	assert_eq(run.get_leveling().gain_xp(50), 3)
	assert_eq(run.get_leveling().get_level(), 4)
	assert_eq(run.get_leveling().get_xp(), 3)
	assert_eq(run.get_leveling().get_xp_threshold(), 22)


func test_pending_level_ups_are_taken_one_by_one() -> void:
	var run := _run()
	run.get_leveling().gain_xp(12)
	run.get_leveling().gain_xp(15)

	assert_true(run.get_leveling().take_pending_level_up())
	assert_true(run.get_leveling().take_pending_level_up())
	assert_false(run.get_leveling().take_pending_level_up())
	assert_false(run.get_leveling().has_pending_level_up())


func test_chosen_upgrades_are_remembered_in_order_with_their_counts() -> void:
	var run := _run()
	var double_shot := AbilityStatsFixture.build_option(
		"double_shot", AbilityUpgradeOption.Scope.FIREBALL, AbilityStatsFixture.build_piercing()
	)
	var piercing := AbilityStatsFixture.build_option(
		"piercing", AbilityUpgradeOption.Scope.FIREBALL, AbilityStatsFixture.build_piercing()
	)
	run.get_leveling().choose_upgrade(double_shot)
	run.get_leveling().choose_upgrade(piercing)
	run.get_leveling().choose_upgrade(piercing)

	assert_eq(
		run.get_leveling().get_chosen_upgrade_ids(),
		["double_shot", "piercing", "piercing"] as Array[String]
	)
	assert_eq(
		run.get_leveling().get_pick_counts(),
		{"double_shot": 1, "piercing": 2} as Dictionary[String, int]
	)


func test_kills_damage_and_loot_add_up() -> void:
	var run := _run()
	run.record_kills(2)
	run.record_kills(1)
	run.add_damage_dealt(4.5)
	run.add_damage_dealt(1.5)
	run.collect_loot("raw_ore_copper", 2)
	run.collect_loot("raw_ore_copper", 1)
	run.collect_loot("ingot_copper", 1)

	assert_eq(run.get_kills(), 3)
	assert_eq(run.get_damage_dealt(), 6.0)
	assert_eq(run.get_loot(), {"raw_ore_copper": 3, "ingot_copper": 1} as Dictionary[String, int])


func test_the_loot_is_a_copy() -> void:
	var run := _run()
	run.collect_loot("raw_ore_copper", 1)
	run.get_loot()["raw_ore_copper"] = 99

	assert_eq(run.get_loot()["raw_ore_copper"], 1)


func test_the_end_condition_completes_the_run_once() -> void:
	var run := _run()
	run.advance_time(59999.0)
	assert_false(run.check_end(0), "vor dem Ende der letzten Welle")
	run.advance_time(1.0)
	assert_false(run.check_end(1), "noch ein Gegner")

	assert_true(run.check_end(0))
	assert_eq(run.get_phase(), DungeonRun.Phase.ENDED)
	assert_eq(run.get_ending(), DungeonRun.Ending.COMPLETED)
	assert_false(run.check_end(0), "nur einmal")


func test_the_death_waits_for_the_delay_and_then_ends_once() -> void:
	var run := _run()
	assert_true(run.report_death())
	assert_eq(run.get_phase(), DungeonRun.Phase.DYING)
	assert_false(run.report_death(), "schon entschieden")

	assert_false(run.advance_death(1199.0))
	assert_true(run.advance_death(1.0))
	assert_eq(run.get_phase(), DungeonRun.Phase.ENDED)
	assert_eq(run.get_ending(), DungeonRun.Ending.DIED)
	assert_false(run.advance_death(100.0))


func test_time_stops_with_the_death_and_no_end_condition_counts_then() -> void:
	var run := _run()
	run.advance_time(1000.0)
	run.report_death()
	run.advance_time(1000.0)

	assert_eq(run.get_elapsed_seconds(), 1.0)
	run.advance_time(60000.0)
	assert_false(run.check_end(0))


func test_the_death_delay_does_not_run_before_the_death() -> void:
	var run := _run()

	assert_false(run.advance_death(5000.0))
	assert_eq(run.get_phase(), DungeonRun.Phase.RUNNING)


func test_without_a_delay_the_death_ends_at_once() -> void:
	var run := DungeonRun.create(_config, _dungeon, 0.0)
	run.start()

	assert_true(run.report_death())
	assert_eq(run.get_phase(), DungeonRun.Phase.ENDED)
	assert_eq(run.get_ending(), DungeonRun.Ending.DIED)


func test_giving_up_ends_the_run_as_died_at_once() -> void:
	var run := _run()

	assert_true(run.forfeit())
	assert_eq(run.get_phase(), DungeonRun.Phase.ENDED)
	assert_eq(run.get_ending(), DungeonRun.Ending.DIED)
	assert_false(run.forfeit())


func test_the_result_has_the_numbers_of_the_run() -> void:
	var run := _run()
	run.advance_time(12500.0)
	run.get_leveling().gain_xp(12)
	run.record_kills(4)
	run.add_damage_dealt(20.0)
	run.collect_loot("raw_ore_copper", 2)
	run.forfeit()

	var result := run.build_result()

	assert_eq(result.ending, DungeonRun.Ending.DIED)
	assert_eq(result.elapsed_seconds, 12.5)
	assert_eq(result.level, 2)
	assert_eq(result.kills, 4)
	assert_eq(result.damage_dealt, 20.0)
	assert_eq(result.loot, {"raw_ore_copper": 2} as Dictionary[String, int])

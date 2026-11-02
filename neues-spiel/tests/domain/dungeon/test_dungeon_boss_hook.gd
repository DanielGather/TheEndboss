extends GutTest

# Neu (PRD_Dungeon_Skalierung 10, Schritt 13): der Anschluss für einen Boss: `DungeonBossDef`, die
# Endbedingung "Boss besiegt", der Zeitpunkt (`DungeonRun.is_boss_due`) und der ruhende Director.
# Der Boss selbst folgt in einem eigenen PRD.

var _dungeon: DungeonDef
var _config: DungeonConfig


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_dungeon = DungeonConfigFixture.build_dungeon()
	_dungeon.end_condition = BossKilledEndCondition.new()
	_dungeon.boss = DungeonBossDef.new()
	_dungeon.boss.boss_id = "warlock"
	_dungeon.boss.spawn_at_sec = 10.0


func _run() -> DungeonRun:
	var run := DungeonRun.create(_config, _dungeon, 1200.0)
	run.start()
	return run


func test_a_dungeon_with_a_boss_and_the_matching_end_condition_is_valid() -> void:
	assert_eq(_dungeon.validate(), [] as Array[String])


func test_the_boss_end_condition_needs_a_boss() -> void:
	_dungeon.boss = null

	assert_string_contains(" ".join(_dungeon.validate()), "braucht einen boss")


func test_the_boss_checks_its_values() -> void:
	var boss := DungeonBossDef.new()
	boss.spawn_at_sec = -1.0
	boss.scaling = ScalingFixture.build_hp_tier_override(ScalingFixture.build_linear(0.1))
	var problems := " ".join(boss.validate())

	for expected_part: String in ["boss_id", "spawn_at_sec", "scaling braucht scale_with_tier"]:
		assert_string_contains(problems, expected_part)
	boss.boss_id = "warlock"
	boss.spawn_at_sec = 0.0
	boss.scale_with_tier = true
	assert_eq(boss.validate(), [] as Array[String])


func test_the_end_condition_is_met_only_when_the_boss_is_killed() -> void:
	var condition := BossKilledEndCondition.new()

	assert_false(condition.is_met(9999.0, 0, false))
	assert_true(condition.is_met(0.0, 99, true))
	assert_eq(condition.validate(), [] as Array[String])


func test_the_existing_end_conditions_ignore_the_boss() -> void:
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 60.0
	var defeat_all := DefeatAllEnemiesEndCondition.new()
	defeat_all.last_wave_ends_at_sec = 60.0

	for condition: DungeonEndCondition in [timer, defeat_all, PlayerDeathEndCondition.new()]:
		assert_eq(condition.is_met(10.0, 5, true), condition.is_met(10.0, 5, false))


func test_the_boss_is_claimed_once_at_its_time() -> void:
	var hook := BossHook.create(_dungeon.boss)

	assert_false(hook.claim_if_due(0.0), "bei 0 s noch nicht")
	assert_false(hook.claim_if_due(9.9))
	assert_true(hook.claim_if_due(10.0))
	assert_false(hook.claim_if_due(11.0), "nur einmal")


func test_a_dungeon_without_a_boss_never_has_one_due() -> void:
	var hook := BossHook.create(null)

	assert_false(hook.claim_if_due(100000.0))
	assert_false(hook.is_director_paused())
	assert_false(hook.is_killed())


func test_killing_the_boss_completes_the_run() -> void:
	var run := _run()
	var hook := BossHook.create(_dungeon.boss)
	run.advance_time(10000.0)
	hook.claim_if_due(run.get_elapsed_seconds())
	assert_false(run.check_end(0, hook.is_killed()), "der Boss lebt noch")

	hook.report_killed()

	assert_true(run.check_end(0, hook.is_killed()))
	assert_eq(run.get_ending(), DungeonRun.Ending.COMPLETED)


func test_a_kill_report_before_the_boss_was_called_does_not_count() -> void:
	var hook := BossHook.create(_dungeon.boss)

	hook.report_killed()

	assert_false(hook.is_killed())


func test_the_director_rests_while_the_boss_lives_if_the_dungeon_wants_it() -> void:
	var hook := BossHook.create(_dungeon.boss)
	assert_false(hook.is_director_paused(), "vor dem Boss läuft er")

	hook.claim_if_due(10.0)
	assert_true(hook.is_director_paused())

	hook.report_killed()
	assert_false(hook.is_director_paused())


func test_the_director_keeps_running_if_the_boss_does_not_stop_it() -> void:
	_dungeon.boss.stop_director_during_boss = false
	var hook := BossHook.create(_dungeon.boss)

	hook.claim_if_due(10.0)

	assert_false(hook.is_director_paused())

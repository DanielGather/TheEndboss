extends GutTest

# Neu (Wunsch von Daniel, aufbauend auf PRD_Dungeon_Skalierung 9): Nach einer geschafften Stufe
# kann der Spieler endlos weiterspielen. `EndlessContinuation` hält die Entscheidung; die Druckphase
# beginnt ab dem Moment der Entscheidung (`RunEnemyScaling.start_overtime`).

const TOLERANCE: float = 0.001

var _dungeon: DungeonDef


func before_each() -> void:
	_dungeon = DungeonConfigFixture.build_dungeon()
	_dungeon.allows_endless_continuation = true


func test_it_is_offered_when_the_end_condition_is_met_and_the_dungeon_allows_it() -> void:
	var continuation := EndlessContinuation.create(_dungeon)

	assert_false(continuation.should_offer(false), "die Stufe ist noch nicht geschafft")
	assert_true(continuation.should_offer(true))


func test_it_is_not_offered_if_the_dungeon_does_not_allow_it() -> void:
	_dungeon.allows_endless_continuation = false

	assert_false(EndlessContinuation.create(_dungeon).should_offer(true))


func test_after_continuing_it_is_not_offered_again_and_the_start_is_remembered() -> void:
	var continuation := EndlessContinuation.create(_dungeon)
	assert_false(continuation.is_continued())

	continuation.accept(300.0)

	assert_true(continuation.is_continued())
	assert_eq(continuation.get_started_at_sec(), 300.0)
	assert_false(continuation.should_offer(true))


func test_after_declining_it_is_not_offered_again() -> void:
	var continuation := EndlessContinuation.create(_dungeon)

	continuation.decline()

	assert_false(continuation.should_offer(true))
	assert_false(continuation.is_continued())


func test_the_overtime_starts_at_the_moment_of_the_decision_and_grows_from_there() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	var run_scaling := RunEnemyScaling.create(
		content.create_resolver(), _dungeon, content.enemies, 1
	)
	var base_hp := content.get_enemy("skeleton_melee").hp
	var base_overtime := run_scaling.get_overtime()
	assert_false(base_overtime.is_active(10000.0), "vorher ausgeschaltet")

	run_scaling.start_overtime(300.0)

	assert_true(run_scaling.get_overtime().is_active(300.0))
	assert_false(run_scaling.get_overtime().is_active(299.0))
	# Zu Beginn kein Sprung durch die Druckphase (nur die Zeitskalierung des Dungeons: +25 % je
	# Minute).
	assert_almost_eq(run_scaling.scale("skeleton_melee", 300.0).hp, base_hp * 2.25, TOLERANCE)
	var one_minute_later := run_scaling.scale("skeleton_melee", 360.0).hp
	assert_almost_eq(one_minute_later, base_hp * (1.0 + 0.25 * 6.0) * 1.6, 0.01)
	assert_false(base_overtime.enabled, "die Config des Dungeons bleibt unverändert")


func test_the_director_uses_the_new_overtime_for_its_credits() -> void:
	var director := DirectorFixture.build_director()
	director.max_banked_credits = 100000.0
	director.max_spawns_per_tick = 100000
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]
	var director_run := DirectorRun.create(
		director, DirectorFixture.build_no_elites(), entries, PackedFloat64Array([1.0]), 1
	)
	var overtime := OvertimeConfig.new()
	overtime.enabled = true
	overtime.start_at_sec = 0.0
	overtime.credits = ScalingFixture.build_exponential(2.0)
	var rng := DirectorFixture.seeded(1)
	var before := director_run.advance(60.0, 10000.0, {}, 0, 1000000, rng).get_total_count()

	director_run.set_overtime(overtime)
	var after := director_run.advance(120.0, 10000.0, {}, 0, 1000000, rng).get_total_count()

	assert_eq(before, 10)
	assert_gt(after, before, "mit der Druckphase mehr Credits")


func test_the_real_crypt_allows_endless_continuation() -> void:
	var crypt := load("res://src/config/dungeon/dungeons/crypt.tres") as DungeonDef

	assert_true(crypt.allows_endless_continuation)

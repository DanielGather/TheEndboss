extends GutTest

# Neu (PRD_Dungeon_Skalierung 7.3 und Akzeptanzkriterium 10): `DirectorRun` führt das Credit-Konto:
# Zuwachs je Takt nach Rate und Kurven, Schonfrist, Obergrenze `max_banked_credits`.

var _director: DirectorConfig
var _entries: Array[EnemyPoolEntry]


func before_each() -> void:
	_director = DirectorFixture.build_director()
	_entries = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]


func _create(tier: int = 1) -> DirectorRun:
	return DirectorRun.create(
		_director, DirectorFixture.build_no_elites(), _entries, PackedFloat64Array([1.0]), tier
	)


func _advance(director_run: DirectorRun, elapsed_seconds: float, delta_ms: float) -> SpawnPlan:
	return director_run.advance(
		elapsed_seconds, delta_ms, DirectorFixture.no_alive(), 0, 1000, DirectorFixture.seeded(1)
	)


func test_the_account_starts_with_the_starting_credits_capped_at_the_maximum() -> void:
	_director.starting_credits = 5.0
	assert_eq(_create().get_credits(), 5.0)

	_director.starting_credits = 500.0
	assert_eq(_create().get_credits(), 60.0)


func test_nothing_happens_before_the_start_delay() -> void:
	_director.start_delay_sec = 2.0
	_director.starting_credits = 10.0
	var director_run := _create()

	var spawn_plan := _advance(director_run, 1.0, 1000.0)

	assert_eq(spawn_plan.groups.size(), 0)
	assert_eq(director_run.get_credits(), 10.0, "kein Zuwachs in der Schonfrist")


func test_a_disabled_director_buys_nothing() -> void:
	_director.enabled = false
	_director.starting_credits = 10.0

	assert_eq(_advance(_create(), 5.0, 1000.0).groups.size(), 0)


func test_credits_grow_by_the_rate_per_tick_and_a_purchase_spends_them() -> void:
	_director.base_credits_per_sec = 2.0
	_director.tick_ms = 500.0
	_director.max_spawns_per_tick = 1
	var director_run := _create()

	var spawn_plan := _advance(director_run, 0.5, 500.0)

	# Ein Takt: 2 Credits/s mal 0,5 s = 1 Credit, ein Skelett kostet 1.
	assert_eq(spawn_plan.get_total_count(), 1)
	assert_eq(director_run.get_credits(), 0.0)


func test_nothing_is_bought_between_two_ticks() -> void:
	_director.tick_ms = 1000.0
	var director_run := _create()

	assert_eq(_advance(director_run, 0.4, 400.0).groups.size(), 0)
	assert_eq(_advance(director_run, 0.8, 400.0).groups.size(), 0)
	assert_eq(_advance(director_run, 1.2, 400.0).groups.size(), 1, "der Takt läuft nach 1000 ms ab")


func test_a_long_step_runs_several_ticks() -> void:
	_director.tick_ms = 1000.0
	_director.max_spawns_per_tick = 1
	var director_run := _create()

	var spawn_plan := _advance(director_run, 3.0, 3000.0)

	assert_eq(spawn_plan.get_total_count(), 3)


func test_the_account_never_exceeds_the_maximum() -> void:
	_director.max_banked_credits = 5.0
	_entries = [DirectorFixture.build_entry("expensive")]
	var director_run := DirectorRun.create(
		_director, DirectorFixture.build_no_elites(), _entries, PackedFloat64Array([1000.0]), 1
	)

	for second in 100:
		_advance(director_run, second + 1.0, 1000.0)

	assert_eq(director_run.get_credits(), 5.0)


func test_the_rate_follows_the_tier_and_time_curves() -> void:
	_director.credits_per_tier = ScalingFixture.build_linear(1.0)
	_director.credits_per_minute = ScalingFixture.build_linear(1.0)
	_entries = [DirectorFixture.build_entry("expensive")]
	var director_run := DirectorRun.create(
		_director, DirectorFixture.build_no_elites(), _entries, PackedFloat64Array([1000.0]), 3
	)

	# Stufe 3: x3. Minute 1 (60 s): x2. Rate 1 mal 3 mal 2 = 6 Credits/s, ein Takt von 1 s.
	_advance(director_run, 60.0, 1000.0)

	assert_almost_eq(director_run.get_credits(), 6.0, 0.001)


func test_the_total_limit_and_earlier_packs_of_the_same_step_count() -> void:
	_director.max_spawns_per_tick = 10
	_director.base_credits_per_sec = 100.0
	_director.tick_ms = 500.0
	_entries = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]
	var director_run := _create()

	var spawn_plan := director_run.advance(
		1.0, 1000.0, DirectorFixture.no_alive(), 0, 7, DirectorFixture.seeded(2)
	)

	assert_eq(spawn_plan.get_total_count(), 7, "zwei Takte, zusammen nie über der Grenze von 7")

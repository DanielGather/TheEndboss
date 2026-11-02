extends GutTest

# Neu (PRD_Dungeon_Skalierung 7.3 und Akzeptanzkriterien 9, 10, 14): `SpawnPlanner.plan` kauft
# aus dem Pool nach Kosten, Gewicht, Verfügbarkeit, `minTier`, `maxAlive` und der Gesamtgrenze,
# höchstens `max_spawns_per_tick` Mal, und ist mit gleichem Seed und Zustand reproduzierbar.


func _plan(
	planner: SpawnPlanner,
	credits: float,
	elapsed_seconds: float = 0.0,
	alive: Dictionary[String, int] = {},
	total_alive: int = 0,
	max_total_alive: int = 1000,
	seed_value: int = 1
) -> SpawnPlan:
	return planner.plan(
		credits,
		elapsed_seconds,
		alive,
		total_alive,
		max_total_alive,
		DirectorFixture.seeded(seed_value)
	)


func test_nothing_is_bought_without_credits_or_pool() -> void:
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry()]
	var planner := DirectorFixture.build_planner(entries, [1.0], DirectorFixture.build_director())

	assert_eq(_plan(planner, 0.5).groups.size(), 0, "zu wenig für einen Gegner")
	var empty_planner := DirectorFixture.build_planner(
		[] as Array[EnemyPoolEntry], [], DirectorFixture.build_director()
	)
	assert_eq(_plan(empty_planner, 100.0).groups.size(), 0)


func test_the_spent_credits_never_exceed_the_account() -> void:
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 5)]
	var planner := DirectorFixture.build_planner(entries, [2.0], DirectorFixture.build_director())

	for seed_value in 30:
		var spawn_plan := _plan(planner, 7.0, 0.0, {}, 0, 1000, seed_value)

		assert_lte(spawn_plan.spent_credits, 7.0, "Seed %d" % seed_value)


func test_at_most_max_spawns_per_tick_purchases_are_made() -> void:
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 3
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry()]
	var planner := DirectorFixture.build_planner(entries, [1.0], director)

	var spawn_plan := _plan(planner, 1000.0)

	assert_eq(spawn_plan.groups.size(), 3)
	assert_eq(spawn_plan.get_total_count(), 3)
	assert_eq(spawn_plan.spent_credits, 3.0)


func test_the_pack_size_is_within_the_range_and_limited_by_the_account() -> void:
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 2, 5)]
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 1
	var planner := DirectorFixture.build_planner(entries, [1.0], director)

	for seed_value in 30:
		var group := _plan(planner, 3.0, 0.0, {}, 0, 1000, seed_value).groups[0]

		assert_between(group.count, 2, 3, "höchstens drei bezahlbar, Seed %d" % seed_value)
		assert_eq(group.cost, group.count * 1.0)


func test_when_the_chosen_entry_is_too_expensive_the_director_saves_instead_of_buying_cheaper(
) -> void:
	var entries: Array[EnemyPoolEntry] = [
		DirectorFixture.build_entry("mage", 1000000.0, 2, 2),
		DirectorFixture.build_entry("skeleton_melee", 1.0),
	]
	var planner := DirectorFixture.build_planner(
		entries, [5.0, 1.0], DirectorFixture.build_director()
	)

	var spawn_plan := _plan(planner, 4.0)

	assert_eq(
		spawn_plan.groups.size(), 0, "2 mal 5 Credits sind nicht bezahlbar, also wird gespart"
	)
	assert_eq(spawn_plan.spent_credits, 0.0)


func test_an_expensive_entry_is_bought_once_the_account_covers_it() -> void:
	var entries: Array[EnemyPoolEntry] = [
		DirectorFixture.build_entry("mage", 1000000.0, 2, 2),
		DirectorFixture.build_entry("skeleton_melee", 1.0),
	]
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 1
	var planner := DirectorFixture.build_planner(entries, [5.0, 1.0], director)

	var spawn_plan := _plan(planner, 10.0)

	assert_eq(spawn_plan.get_count_of("mage"), 2)
	assert_eq(spawn_plan.spent_credits, 10.0)


func test_availability_by_time_and_tier_is_respected() -> void:
	var late := DirectorFixture.build_entry("late")
	late.available_from_sec = 30.0
	var early_only := DirectorFixture.build_entry("early_only")
	early_only.available_until_sec = 10.0
	var high_tier := DirectorFixture.build_entry("high_tier")
	high_tier.min_tier = 5
	var entries: Array[EnemyPoolEntry] = [late, early_only, high_tier]
	var planner := DirectorFixture.build_planner(
		entries, [1.0, 1.0, 1.0], DirectorFixture.build_director(), 1
	)

	var at_five := _plan(planner, 100.0, 5.0)
	var at_forty := _plan(planner, 100.0, 40.0)

	assert_eq(at_five.get_count_of("late"), 0)
	assert_eq(at_five.get_count_of("high_tier"), 0, "Stufe 1 liegt unter minTier 5")
	assert_gt(at_five.get_count_of("early_only"), 0)
	assert_eq(at_forty.get_count_of("early_only"), 0, "nach availableUntilSec")
	assert_gt(at_forty.get_count_of("late"), 0)
	var tier_five_planner := DirectorFixture.build_planner(
		entries, [1.0, 1.0, 1.0], DirectorFixture.build_director(), 5
	)
	assert_gt(_plan(tier_five_planner, 100.0, 5.0).get_count_of("high_tier"), 0)


func test_max_alive_limits_an_entry_including_those_bought_in_the_same_plan() -> void:
	var limited := DirectorFixture.build_entry("limited", 1.0, 1, 5)
	limited.max_alive = 4
	var entries: Array[EnemyPoolEntry] = [limited]
	var planner := DirectorFixture.build_planner(entries, [1.0], DirectorFixture.build_director())

	var spawn_plan := _plan(planner, 1000.0, 0.0, {"limited": 1} as Dictionary[String, int], 1)

	assert_eq(spawn_plan.get_count_of("limited"), 3, "4 minus 1 lebender")


func test_the_total_limit_stops_buying() -> void:
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 5)]
	var planner := DirectorFixture.build_planner(entries, [1.0], DirectorFixture.build_director())

	var full := _plan(planner, 1000.0, 0.0, {}, 10, 10)
	var nearly_full := _plan(planner, 1000.0, 0.0, {}, 8, 10)

	assert_eq(full.groups.size(), 0)
	assert_lte(nearly_full.get_total_count(), 2)
	assert_gt(nearly_full.get_total_count(), 0)


func test_the_weight_decides_how_often_an_entry_is_chosen() -> void:
	var entries: Array[EnemyPoolEntry] = [
		DirectorFixture.build_entry("common", 9.0), DirectorFixture.build_entry("rare", 1.0)
	]
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 1
	var planner := DirectorFixture.build_planner(entries, [1.0, 1.0], director)
	var rng := DirectorFixture.seeded(3)
	var common_count := 0

	for purchase in 1000:
		var group := planner.plan(10.0, 0.0, {}, 0, 100000, rng).groups[0]
		common_count += 1 if group.enemy_id == "common" else 0

	assert_between(common_count, 850, 950, "etwa 90 %")


func test_a_weight_curve_changes_the_odds_with_the_run_time() -> void:
	var rising := DirectorFixture.build_entry("rising", 1.0)
	rising.weight_per_minute = ScalingFixture.build_linear(9.0)
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("flat", 1.0), rising]
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 1
	var planner := DirectorFixture.build_planner(entries, [1.0, 1.0], director)
	var rng := DirectorFixture.seeded(5)
	var rising_early := 0
	var rising_late := 0

	for purchase in 1000:
		rising_early += (
			1 if planner.plan(10.0, 0.0, {}, 0, 100000, rng).groups[0].enemy_id == "rising" else 0
		)
		rising_late += (
			1 if planner.plan(10.0, 60.0, {}, 0, 100000, rng).groups[0].enemy_id == "rising" else 0
		)

	assert_between(rising_early, 400, 600, "Minute 0: Gewicht 1 zu 1")
	assert_between(rising_late, 850, 950, "Minute 1: Gewicht 10 zu 1")


func test_packs_appear_on_an_allowed_side() -> void:
	var director := DirectorFixture.build_director()
	director.spawn_sides = DirectorConfig.Side.LEFT | DirectorConfig.Side.RIGHT
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry()]
	var planner := DirectorFixture.build_planner(entries, [1.0], director)

	for seed_value in 20:
		for group in _plan(planner, 100.0, 0.0, {}, 0, 1000, seed_value).groups:
			assert_true(group.side in [DirectorConfig.Side.LEFT, DirectorConfig.Side.RIGHT])
			assert_between(group.along_roll, 0.0, 1.0)


func test_the_same_seed_and_state_give_the_same_plan() -> void:
	var entries: Array[EnemyPoolEntry] = [
		DirectorFixture.build_entry("a", 3.0, 1, 4), DirectorFixture.build_entry("b", 2.0, 2, 3)
	]
	var planner := DirectorFixture.build_planner(
		entries, [1.0, 2.0], DirectorFixture.build_director()
	)

	var first := _plan(planner, 40.0, 12.0, {"a": 2} as Dictionary[String, int], 2, 1000, 77)
	var second := _plan(planner, 40.0, 12.0, {"a": 2} as Dictionary[String, int], 2, 1000, 77)

	assert_eq(first.groups.size(), second.groups.size())
	for group_index in first.groups.size():
		assert_eq(first.groups[group_index].enemy_id, second.groups[group_index].enemy_id)
		assert_eq(first.groups[group_index].count, second.groups[group_index].count)
		assert_eq(first.groups[group_index].side, second.groups[group_index].side)
		assert_eq(first.groups[group_index].along_roll, second.groups[group_index].along_roll)
	assert_eq(first.spent_credits, second.spent_credits)


func test_the_inputs_are_not_changed() -> void:
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry()]
	var planner := DirectorFixture.build_planner(entries, [1.0], DirectorFixture.build_director())
	var alive: Dictionary[String, int] = {"skeleton_melee": 1}

	_plan(planner, 50.0, 0.0, alive, 1)

	assert_eq(alive, {"skeleton_melee": 1} as Dictionary[String, int])

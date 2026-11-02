extends GutTest

# Neu (PRD_Dungeon_Skalierung 7.2): Prüfungen, Verfügbarkeit, Gewicht und Preis eines Pool-Eintrags
# und die Prüfungen von `DungeonDef` und `DungeonContent` für den Director-Betrieb.


func _problems_of(config: Variant) -> String:
	return " ".join(config.validate())


func test_a_valid_entry_has_no_problems() -> void:
	assert_eq(DirectorFixture.build_entry().validate(), [] as Array[String])
	assert_false(EnemyPoolEntry.new().validate().is_empty(), "ohne enemy_id ungültig")


func test_invalid_values_are_reported() -> void:
	var entry := DirectorFixture.build_entry("skeleton_melee", 0.0, 0, -1)
	entry.cost = -1.0
	entry.available_from_sec = -1.0
	entry.min_tier = 0
	entry.max_alive = -1
	var problems := _problems_of(entry)

	for expected_part: String in [
		"weight", "cost", "pack_min", "pack_max", "available_from_sec", "min_tier", "max_alive"
	]:
		assert_string_contains(problems, expected_part)


func test_availability_ending_before_the_start_is_reported() -> void:
	var entry := DirectorFixture.build_entry()
	entry.available_from_sec = 30.0
	entry.available_until_sec = 10.0

	assert_string_contains(_problems_of(entry), "available_until_sec")


func test_a_broken_weight_curve_is_reported() -> void:
	var entry := DirectorFixture.build_entry()
	entry.weight_per_minute = ScalingFixture.build_exponential(0.0)

	assert_string_contains(_problems_of(entry), "weight_per_minute: factor")


func test_is_available_checks_time_and_tier() -> void:
	var entry := DirectorFixture.build_entry()
	entry.available_from_sec = 10.0
	entry.available_until_sec = 20.0
	entry.min_tier = 3

	assert_false(entry.is_available(5.0, 3))
	assert_true(entry.is_available(10.0, 3), "Grenzen eingeschlossen")
	assert_true(entry.is_available(20.0, 3))
	assert_false(entry.is_available(21.0, 3))
	assert_false(entry.is_available(15.0, 2))


func test_the_weight_follows_the_curve_and_is_never_negative() -> void:
	var entry := DirectorFixture.build_entry("skeleton_melee", 2.0)
	assert_eq(entry.get_weight(5.0), 2.0)

	entry.weight_per_minute = ScalingFixture.build_linear(0.5)
	assert_almost_eq(entry.get_weight(2.0), 4.0, 0.001)

	entry.weight_per_minute = ScalingFixture.build_linear(-1.0)
	assert_eq(entry.get_weight(5.0), 0.0)


func test_the_cost_is_the_entry_cost_or_the_cost_of_the_enemy() -> void:
	var enemy_def := EnemyFixture.build_ranged()
	enemy_def.spawn_cost = 3.0
	var entry := DirectorFixture.build_entry("goblin_ranged")

	assert_eq(entry.get_cost(enemy_def), 3.0)
	entry.cost = 7.0
	assert_eq(entry.get_cost(enemy_def), 7.0)


func test_an_enemy_needs_a_positive_spawn_cost() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.spawn_cost = 0.0

	assert_string_contains(EnemyFixture.problems_of(enemy_def), "spawn_cost")


func test_the_real_enemies_cost_one_three_and_five_credits() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent

	assert_eq(content.get_enemy("skeleton_melee").spawn_cost, 1.0)
	assert_eq(content.get_enemy("goblin_ranged").spawn_cost, 3.0)
	assert_eq(content.get_enemy("cultist_mage").spawn_cost, 5.0)


func test_a_director_dungeon_needs_a_pool_and_no_defeat_all_end() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.spawn_mode = DungeonDef.SpawnMode.DIRECTOR
	var problems := _problems_of(dungeon)
	assert_string_contains(problems, "enemy_pool ist leer")
	assert_string_contains(problems, "Alle besiegen endet nie")

	dungeon.enemy_pool = [DirectorFixture.build_entry()] as Array[EnemyPoolEntry]
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 60.0
	dungeon.end_condition = timer
	assert_eq(dungeon.validate(), [] as Array[String])


func test_a_director_only_dungeon_needs_no_waves() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.spawn_mode = DungeonDef.SpawnMode.DIRECTOR
	dungeon.enemy_pool = [DirectorFixture.build_entry()] as Array[EnemyPoolEntry]
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 60.0
	dungeon.end_condition = timer
	dungeon.scripted_waves = [] as Array[DungeonWaveDef]
	assert_eq(dungeon.validate(), [] as Array[String])

	dungeon.spawn_mode = DungeonDef.SpawnMode.HYBRID
	assert_string_contains(_problems_of(dungeon), "scripted_waves ist leer")


func test_a_broken_entry_is_reported_with_its_position() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.spawn_mode = DungeonDef.SpawnMode.HYBRID
	dungeon.enemy_pool = (
		[DirectorFixture.build_entry(), EnemyPoolEntry.new()] as Array[EnemyPoolEntry]
	)
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 60.0
	dungeon.end_condition = timer

	assert_string_contains(_problems_of(dungeon), "enemy_pool[1]: enemy_id fehlt")


func test_a_tier_pool_replaces_the_pool_of_the_dungeon_for_that_tier() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	var base_entry := DirectorFixture.build_entry("skeleton_melee")
	var tier_entry := DirectorFixture.build_entry("goblin_ranged")
	dungeon.enemy_pool = [base_entry] as Array[EnemyPoolEntry]
	var tier_override := ScalingFixture.build_tier_override(5)
	tier_override.enemy_pool = [tier_entry] as Array[EnemyPoolEntry]
	dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	assert_eq(dungeon.get_enemy_pool(4), [base_entry] as Array[EnemyPoolEntry])
	assert_eq(dungeon.get_enemy_pool(5), [tier_entry] as Array[EnemyPoolEntry])


func test_the_content_reports_a_pool_entry_for_an_unknown_enemy() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons[0].enemy_pool = [DirectorFixture.build_entry("ghost")] as Array[EnemyPoolEntry]

	assert_string_contains(_problems_of(content), 'enemy_pool[0]: Gegner "ghost" ist unbekannt')


func test_pack_positions_are_spread_around_the_anchor_on_the_side() -> void:
	var world := Vector2(3000.0, 1688.0)
	var anchor := EdgeSpawn.place_on_side(DirectorConfig.Side.LEFT, 0.5, world, 80.0)
	assert_eq(anchor, Vector2(-80.0, 844.0))
	assert_eq(
		EdgeSpawn.place_on_side(DirectorConfig.Side.TOP, 0.5, world, 80.0), Vector2(1500.0, -80.0)
	)
	assert_eq(
		EdgeSpawn.place_on_side(DirectorConfig.Side.BOTTOM, 0.0, world, 80.0), Vector2(0.0, 1768.0)
	)
	assert_eq(
		EdgeSpawn.place_on_side(DirectorConfig.Side.RIGHT, 1.0, world, 80.0),
		Vector2(3080.0, 1688.0)
	)

	var positions := EdgeSpawn.pick_pack(
		DirectorConfig.Side.LEFT, 0.5, 20, world, 80.0, 60.0, DirectorFixture.seeded(1)
	)

	assert_eq(positions.size(), 20)
	for position in positions:
		assert_lte(absf(position.x - anchor.x), 60.0)
		assert_lte(absf(position.y - anchor.y), 60.0)

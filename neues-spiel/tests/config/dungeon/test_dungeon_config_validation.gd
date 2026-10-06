extends GutTest

# Zu `DUNGEON_CONFIG` (dungeon.config.ts, TheIdle) gibt es in der Referenz keinen Test; alle Tests
# sind neu: die Prüfungen von `DungeonConfig.validate()` (Regel 8) an einer kleinen, gültigen Config
# aus `DungeonConfigFixture`, die ein Test gezielt kaputt macht, dazu `get_xp_threshold`. Die Werte
# der echten `.tres` prüft `test_dungeon_config.gd`.


func _problems_of(config: DungeonConfig) -> String:
	return " ".join(config.validate())


func test_a_small_valid_config_has_no_problems() -> void:
	assert_eq(DungeonConfigFixture.build_config().validate(), [] as Array[String])


func test_a_fresh_config_is_invalid() -> void:
	assert_false(DungeonConfig.new().validate().is_empty())


func test_a_world_size_of_zero_below_zero_or_not_finite_is_reported() -> void:
	for invalid_size: Vector2 in [
		Vector2(0.0, 1688.0),
		Vector2(3000.0, 0.0),
		Vector2(3000.0, -1.0),
		Vector2(NAN, 100.0),
		Vector2(100.0, NAN),
		Vector2(100.0, INF),
		Vector2(INF, 100.0)
	]:
		var config := DungeonConfigFixture.build_config()
		config.world_size = invalid_size

		assert_string_contains(_problems_of(config), "world_size", "%s" % invalid_size)


func test_a_player_start_outside_the_world_is_reported_but_the_border_is_valid() -> void:
	var config := DungeonConfigFixture.build_config()
	for invalid_start: Vector2 in [
		Vector2(-1.0, 100.0), Vector2(100.0, -1.0), Vector2(3001.0, 100.0), Vector2(100.0, 1689.0)
	]:
		config.player_start = invalid_start
		assert_string_contains(_problems_of(config), "player_start", "%s" % invalid_start)

	for border_start: Vector2 in [Vector2.ZERO, config.world_size]:
		config.player_start = border_start
		assert_eq(config.validate(), [] as Array[String], "%s" % border_start)


func test_a_hitbox_radius_of_zero_or_below_is_reported() -> void:
	for invalid_radius: float in [0.0, -1.0, NAN, INF]:
		var config := DungeonConfigFixture.build_config()
		config.player_hitbox_radius_px = invalid_radius

		assert_string_contains(
			_problems_of(config), "player_hitbox_radius_px", "%s" % invalid_radius
		)


func test_a_negative_spawn_margin_is_reported_but_zero_is_valid() -> void:
	var config := DungeonConfigFixture.build_config()
	config.spawn_margin_px = 0.0
	assert_eq(config.validate(), [] as Array[String])

	for invalid_margin: float in [-1.0, NAN, INF]:
		config.spawn_margin_px = invalid_margin
		assert_string_contains(_problems_of(config), "spawn_margin_px", "%s" % invalid_margin)


func test_a_spawn_margin_that_leaves_no_room_is_reported() -> void:
	var config := DungeonConfigFixture.build_config()
	config.spawn_margin_px = 844.0

	assert_string_contains(_problems_of(config), "spawn_margin_px")


func test_at_least_one_enemy_may_be_alive() -> void:
	var config := DungeonConfigFixture.build_config()
	config.max_total_alive_enemies = 0

	assert_string_contains(_problems_of(config), "max_total_alive_enemies")


func test_waves_are_required_and_a_problem_of_a_wave_is_reported_with_its_position() -> void:
	var config := DungeonConfigFixture.build_config()
	config.waves = [] as Array[DungeonWaveDef]
	assert_string_contains(_problems_of(config), "waves")

	config = DungeonConfigFixture.build_config()
	var broken_wave := DungeonConfigFixture.build_wave(30.0, 60.0)
	broken_wave.spawns = [] as Array[WaveSpawnEntryDef]
	config.waves = (
		[DungeonConfigFixture.build_wave(0.0, 30.0), broken_wave] as Array[DungeonWaveDef]
	)
	assert_string_contains(_problems_of(config), "waves[1]: spawns")

	config.waves = [null] as Array[DungeonWaveDef]
	assert_string_contains(_problems_of(config), "waves[0]")


func test_an_end_condition_is_required_and_its_problems_are_reported() -> void:
	var config := DungeonConfigFixture.build_config()
	config.end_condition = null
	assert_string_contains(_problems_of(config), "end_condition")

	config.end_condition = DefeatAllEnemiesEndCondition.new()
	assert_string_contains(_problems_of(config), "end_condition: last_wave_ends_at_sec")


func test_defeat_all_must_not_end_before_the_last_wave_ends() -> void:
	var config := DungeonConfigFixture.build_config()
	var condition := DefeatAllEnemiesEndCondition.new()
	condition.last_wave_ends_at_sec = 59.0
	config.end_condition = condition

	assert_string_contains(_problems_of(config), "end_condition")

	condition.last_wave_ends_at_sec = 60.0
	assert_eq(config.validate(), [] as Array[String])


func test_defeat_all_needs_waves_with_an_end() -> void:
	var config := DungeonConfigFixture.build_config()
	var endless_wave := DungeonConfigFixture.build_wave(0.0, INF)
	config.waves = [endless_wave] as Array[DungeonWaveDef]

	assert_string_contains(_problems_of(config), "end_condition")


func test_other_end_conditions_do_not_care_about_the_wave_ends() -> void:
	var config := DungeonConfigFixture.build_config()
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 10.0
	config.end_condition = timer
	assert_eq(config.validate(), [] as Array[String])

	config.end_condition = PlayerDeathEndCondition.new()
	assert_eq(config.validate(), [] as Array[String])


func test_the_xp_table_needs_entries_of_at_least_one() -> void:
	var config := DungeonConfigFixture.build_config()
	config.xp_per_level = [] as Array[int]
	assert_string_contains(_problems_of(config), "xp_per_level")

	config.xp_per_level = [10, 0, 22] as Array[int]
	assert_string_contains(_problems_of(config), "xp_per_level[1]")


func test_at_least_one_choice_per_level_up_is_needed() -> void:
	var config := DungeonConfigFixture.build_config()
	config.upgrade_choices_per_level_up = 0

	assert_string_contains(_problems_of(config), "upgrade_choices_per_level_up")


func test_the_loot_configs_are_required_and_their_problems_are_reported() -> void:
	var config := DungeonConfigFixture.build_config()
	config.exp_orb = null
	config.item_drop = null
	var problems := _problems_of(config)
	assert_string_contains(problems, "exp_orb fehlt")
	assert_string_contains(problems, "item_drop fehlt")

	config = DungeonConfigFixture.build_config()
	config.exp_orb.pickup_radius_px = 0.0
	config.item_drop.sprite_scale = 0.0
	problems = _problems_of(config)
	assert_string_contains(problems, "exp_orb: pickup_radius_px")
	assert_string_contains(problems, "item_drop: sprite_scale")


func test_an_exp_orb_needs_a_texture() -> void:
	var config := DungeonConfigFixture.build_config()
	config.exp_orb.texture = null

	assert_string_contains(_problems_of(config), "exp_orb: texture")


# --- get_xp_threshold (currentLevelXpThreshold in DungeonWorld.ts) ---


func test_the_threshold_of_a_level_is_the_table_entry_of_that_level() -> void:
	var config := DungeonConfigFixture.build_config()
	config.xp_per_level = [10, 15, 22] as Array[int]

	assert_eq(config.get_xp_threshold(1), 10)
	assert_eq(config.get_xp_threshold(2), 15)
	assert_eq(config.get_xp_threshold(3), 22)


func test_beyond_the_table_the_last_threshold_stays() -> void:
	# Läuft die Liste aus, bleibt die letzte Schwelle für alle weiteren Level-ups bestehen, statt
	# Level-ups unmöglich oder sofort zu machen (Annahme der Referenz).
	var config := DungeonConfigFixture.build_config()
	config.xp_per_level = [10, 15, 22] as Array[int]

	assert_eq(config.get_xp_threshold(4), 22)
	assert_eq(config.get_xp_threshold(50), 22)


func test_a_level_below_one_counts_as_level_one() -> void:
	var config := DungeonConfigFixture.build_config()
	config.xp_per_level = [10, 15, 22] as Array[int]

	assert_eq(config.get_xp_threshold(0), 10)
	assert_eq(config.get_xp_threshold(-3), 10)

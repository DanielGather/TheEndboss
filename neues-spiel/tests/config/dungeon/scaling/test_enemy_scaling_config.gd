extends GutTest

# Neu (PRD_Dungeon_Skalierung 6.3, 7.4 und 8.1): Config-Test nach Regel 8 für die globale
# Gegner-Skalierung, den Director und die Elite-Werte (alle `.tres` laden und `validate()` rufen)
# plus die Default-Werte des PRD, dazu die Ablehnungsfälle. Die Erwartungen stehen im PRD.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon/scaling"
const SCALING_PATH: String = "res://src/config/dungeon/scaling/enemy_scaling.tres"
const DIRECTOR_PATH: String = "res://src/config/dungeon/scaling/director.tres"
const ELITE_PATH: String = "res://src/config/dungeon/scaling/elite.tres"
const TOLERANCE: float = 0.0001

var _scaling: EnemyScalingConfig
var _director: DirectorConfig
var _elite: EliteConfig


func before_all() -> void:
	_scaling = load(SCALING_PATH) as EnemyScalingConfig
	_director = load(DIRECTOR_PATH) as DirectorConfig
	_elite = load(ELITE_PATH) as EliteConfig


func test_all_files_of_the_three_configs_are_valid() -> void:
	for config_script: Script in [EnemyScalingConfig, DirectorConfig, EliteConfig]:
		var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, config_script)

		assert_gt(all_configs.size(), 0, "Keine .tres von %s" % config_script.get_global_name())
		for config in all_configs:
			assert_eq(config.validate(), [] as Array[String], config.resource_path)


func test_hp_grows_by_30_percent_per_tier_and_25_percent_per_minute() -> void:
	# Balancing Dezember 2026: je Stufe exponentiell 1,3, je Minute linear 0,25.
	assert_almost_eq(_scaling.hp.get_tier_multiplier(1), 1.0, TOLERANCE)
	assert_almost_eq(_scaling.hp.get_tier_multiplier(10), pow(1.3, 9.0), TOLERANCE)
	assert_almost_eq(_scaling.hp.get_minute_multiplier(5.0), 2.25, TOLERANCE)


func test_damage_grows_by_13_percent_per_tier_and_4_percent_per_minute() -> void:
	assert_almost_eq(_scaling.damage.get_tier_multiplier(3), 1.2769, TOLERANCE)
	assert_almost_eq(_scaling.damage.get_minute_multiplier(5.0), 1.2, TOLERANCE)


func test_speeds_grow_linearly_and_are_capped() -> void:
	# moveSpeed: perTier linear 0.01 max 1.5, perMinute linear 0.02 max 1.3.
	assert_almost_eq(_scaling.move_speed.get_tier_multiplier(11), 1.1, TOLERANCE)
	assert_almost_eq(_scaling.move_speed.get_tier_multiplier(1000), 1.5, TOLERANCE)
	assert_almost_eq(_scaling.move_speed.get_minute_multiplier(1000.0), 1.3, TOLERANCE)
	# attackSpeed: perTier linear 0.01 max 1.5, perMinute none. projectileSpeed: max 1.4.
	assert_almost_eq(_scaling.attack_speed.get_tier_multiplier(1000), 1.5, TOLERANCE)
	assert_eq(_scaling.attack_speed.get_minute_multiplier(30.0), 1.0)
	assert_almost_eq(_scaling.projectile_speed.get_tier_multiplier(1000), 1.4, TOLERANCE)


func test_xp_reward_does_not_scale_by_default() -> void:
	assert_eq(_scaling.xp_reward.get_tier_multiplier(50), 1.0)
	assert_eq(_scaling.xp_reward.get_minute_multiplier(50.0), 1.0)


func test_the_limits_are_the_values_of_the_prd() -> void:
	assert_eq(_scaling.limits.move_speed_px_max, 320.0)
	assert_eq(_scaling.limits.attack_cooldown_ms_min, 400.0)
	assert_eq(_scaling.limits.projectile_speed_px_max, 700.0)
	assert_eq(_scaling.limits.laser_telegraph_ms_min, 250.0)


func test_tier_one_is_always_the_base_for_every_stat() -> void:
	for stat_scaling: StatScaling in [
		_scaling.hp,
		_scaling.damage,
		_scaling.move_speed,
		_scaling.attack_speed,
		_scaling.projectile_speed,
		_scaling.xp_reward,
	]:
		assert_almost_eq(stat_scaling.get_tier_multiplier(1), 1.0, TOLERANCE)
		assert_almost_eq(stat_scaling.get_minute_multiplier(0.0), 1.0, TOLERANCE)


func test_the_director_has_the_defaults_of_the_prd() -> void:
	assert_true(_director.enabled)
	assert_eq(_director.tick_ms, 500.0)
	assert_eq(_director.start_delay_sec, 2.0)
	assert_eq(_director.starting_credits, 5.0)
	assert_eq(_director.base_credits_per_sec, 1.2)
	assert_eq(_director.max_banked_credits, 60.0)
	assert_eq(_director.max_spawns_per_tick, 4)
	assert_eq(_director.pack_spread_px, 60.0)
	assert_eq(_director.spawn_sides, DirectorConfig.ALL_SIDES)
	assert_almost_eq(_director.credits_per_tier.evaluate(10.0), 1.3, TOLERANCE)
	# Ohne Obergrenze (Wunsch von Daniel vom 21.11.2026, vorher höchstens ×2,5): endlose Dungeons.
	assert_almost_eq(
		_director.credits_per_tier.evaluate(1000.0), 31.0, TOLERANCE, "1 + 0,03 x 1000"
	)
	assert_almost_eq(_director.credits_per_minute.evaluate(2.0), 1.7, TOLERANCE)


func test_the_elite_config_has_the_defaults_of_the_prd() -> void:
	assert_true(_elite.enabled)
	assert_eq(_elite.base_chance, 0.02)
	assert_eq(_elite.max_chance, 0.35)
	assert_eq(_elite.cost_multiplier, 4.0)
	assert_eq(_elite.min_tier_for_elites, 1)
	assert_eq(_elite.multipliers.hp, 4.0)
	assert_eq(_elite.multipliers.damage, 1.5)
	assert_eq(_elite.multipliers.size_scale, 1.75)
	assert_eq(_elite.multipliers.xp_reward, 7.0)
	assert_eq(_elite.visual.outline_width_px, 3.0)
	assert_true(_elite.visual.glow)
	assert_almost_eq(_elite.chance_per_tier.evaluate(10.0), 2.0, TOLERANCE)
	assert_almost_eq(_elite.chance_per_minute.evaluate(4.0), 2.0, TOLERANCE)


func test_the_elite_affix_count_grows_with_the_tier() -> void:
	var expected_entries: Array = [[1, 1, 1], [10, 1, 2], [20, 2, 3]]

	assert_eq(_elite.affix_count.size(), expected_entries.size())
	for entry_index in expected_entries.size():
		var expected: Array = expected_entries[entry_index]
		assert_eq(_elite.affix_count[entry_index].from_tier, expected[0])
		assert_eq(_elite.affix_count[entry_index].min_count, expected[1])
		assert_eq(_elite.affix_count[entry_index].max_count, expected[2])


func test_a_fresh_scaling_config_is_invalid_and_a_missing_part_is_reported() -> void:
	assert_false(EnemyScalingConfig.new().validate().is_empty())

	var scaling := ScalingFixture.build_scaling()
	assert_eq(scaling.validate(), [] as Array[String])
	scaling.hp = null
	assert_string_contains(" ".join(scaling.validate()), "hp fehlt")
	scaling.hp = ScalingFixture.build_stat()
	scaling.limits = null
	assert_string_contains(" ".join(scaling.validate()), "limits fehlt")


func test_a_stat_scaling_needs_both_curves_and_reports_a_broken_one() -> void:
	var stat_scaling := StatScaling.new()
	assert_string_contains(" ".join(stat_scaling.validate()), "per_tier fehlt")
	assert_string_contains(" ".join(stat_scaling.validate()), "per_minute fehlt")

	stat_scaling = ScalingFixture.build_stat(ScalingFixture.build_exponential(0.0))
	assert_string_contains(" ".join(stat_scaling.validate()), "per_tier: factor")


func test_a_limit_of_zero_or_below_is_reported() -> void:
	for limit_name: String in [
		"move_speed_px_max",
		"attack_cooldown_ms_min",
		"projectile_speed_px_max",
		"laser_telegraph_ms_min",
	]:
		var limits := ScalingFixture.build_limits()
		limits.set(limit_name, 0.0)

		assert_string_contains(" ".join(limits.validate()), limit_name)


func test_director_problems_are_reported() -> void:
	assert_eq(ScalingFixture.build_director().validate(), [] as Array[String])

	var director := ScalingFixture.build_director()
	director.tick_ms = 0.0
	director.max_spawns_per_tick = 0
	director.spawn_sides = 0
	director.credits_per_tier = null
	director.max_banked_credits = -1.0
	var problems := " ".join(director.validate())

	for expected_part: String in [
		"tick_ms", "max_spawns_per_tick", "spawn_sides", "credits_per_tier", "max_banked"
	]:
		assert_string_contains(problems, expected_part)


func test_elite_problems_are_reported() -> void:
	assert_eq(ScalingFixture.build_elite().validate(), [] as Array[String])

	var elite := ScalingFixture.build_elite()
	elite.max_chance = 1.5
	elite.cost_multiplier = 0.0
	elite.min_tier_for_elites = 0
	elite.multipliers.hp = 0.0
	elite.visual.outline_width_px = -1.0
	elite.affix_count = [ScalingFixture.build_affix_count(5, 2, 1)] as Array[EliteAffixCount]
	var problems := " ".join(elite.validate())

	for expected_part: String in [
		"max_chance",
		"cost_multiplier",
		"min_tier_for_elites",
		"multipliers: hp",
		"visual: outline_width_px",
		"affix_count[0]: max_count",
		"affix_count braucht einen Eintrag ab Stufe 1",
	]:
		assert_string_contains(problems, expected_part)

extends GutTest

# Neu (PRD_Dungeon_Skalierung 11.2 und Akzeptanzkriterien 21 und 22): die empfohlene Stärke je
# Stufe in den drei Modi, ihre Überschreibung und die Bewertung nach den Schwellen.

var _config: RecommendedPowerConfig
var _dungeon: DungeonDef
var _resolver: DungeonValueResolver
var _enemy_def: MeleeEnemyDef
var _global_scaling: EnemyScalingConfig


func before_each() -> void:
	_config = RecommendedPowerConfig.new()
	_dungeon = DungeonConfigFixture.build_dungeon()
	_enemy_def = EnemyFixture.build_melee("skeleton_melee")
	_global_scaling = ScalingFixture.build_scaling()
	_global_scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.18))
	_global_scaling.damage = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.10))
	_resolver = DungeonValueResolver.create(
		_global_scaling,
		ScalingFixture.build_director(),
		ScalingFixture.build_elite(),
		_config,
		OvertimeConfig.new()
	)


func _recommended(tier: int) -> float:
	var resolved := _resolver.resolve(_dungeon, _enemy_def, tier)
	return RecommendedPower.compute(resolved.recommended_power, resolved, tier)


func test_derived_is_the_base_on_tier_one() -> void:
	assert_eq(_recommended(1), 100.0)


func test_derived_grows_with_the_square_root_of_hp_and_damage() -> void:
	# Stufe 10: Wurzel aus (1,18 hoch 9 mal 1,10 hoch 9).
	assert_almost_eq(_recommended(10), 100.0 * sqrt(pow(1.18, 9.0) * pow(1.10, 9.0)), 0.001)


func test_derived_follows_a_changed_hp_curve_of_the_reference_enemy() -> void:
	var before := _recommended(10)
	_global_scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.30))

	assert_gt(_recommended(10), before)


func test_the_curve_mode_uses_the_curve() -> void:
	_config.mode = RecommendedPowerConfig.Mode.CURVE
	_config.curve = ScalingFixture.build_linear(0.5)

	assert_eq(_recommended(1), 100.0)
	assert_almost_eq(_recommended(3), 200.0, 0.001)


func test_the_table_mode_uses_the_table_and_keeps_the_last_value() -> void:
	_config.mode = RecommendedPowerConfig.Mode.TABLE
	_config.table = [100.0, 130.0, 170.0] as Array[float]

	assert_eq(_recommended(1), 100.0)
	assert_eq(_recommended(3), 170.0)
	assert_eq(_recommended(9), 170.0)


func test_a_dungeon_override_changes_the_mode_for_this_dungeon_only() -> void:
	var values := RecommendedPowerConfig.new()
	values.mode = RecommendedPowerConfig.Mode.TABLE
	values.table = [50.0, 500.0] as Array[float]
	var power_override := RecommendedPowerOverride.new()
	power_override.values = values
	power_override.overridden_fields = PackedStringArray(["mode", "table"])
	_dungeon.power = power_override

	assert_eq(_recommended(2), 500.0)
	assert_eq(
		_resolver.resolve(_dungeon, _enemy_def, 2).get_origin("power.table"),
		ResolvedValues.Origin.DUNGEON
	)
	assert_eq(_config.mode, RecommendedPowerConfig.Mode.DERIVED, "die globale Config bleibt")


func test_a_tier_override_beats_the_dungeon() -> void:
	var values := RecommendedPowerConfig.new()
	values.base = 400.0
	var power_override := RecommendedPowerOverride.new()
	power_override.values = values
	power_override.overridden_fields = PackedStringArray(["base"])
	var tier_override := ScalingFixture.build_tier_override(1)
	tier_override.power = power_override
	_dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	assert_eq(_recommended(1), 400.0)


func test_the_reference_enemy_is_the_set_one_then_the_pool_then_the_first_wave() -> void:
	assert_eq(RecommendedPower.find_reference_enemy_id(_config, _dungeon, 1), "skeleton_melee")

	_dungeon.enemy_pool = [DirectorFixture.build_entry("goblin_ranged")] as Array[EnemyPoolEntry]
	assert_eq(RecommendedPower.find_reference_enemy_id(_config, _dungeon, 1), "goblin_ranged")

	_config.reference_enemy_id = "cultist_mage"
	assert_eq(RecommendedPower.find_reference_enemy_id(_config, _dungeon, 1), "cultist_mage")


func test_the_rating_follows_the_thresholds() -> void:
	# Schwellen 0,8 / 1,0 / 1,3 bei empfohlen 100.
	assert_eq(RecommendedPower.rate(79.0, 100.0, _config), RecommendedPower.Rating.VERY_HARD)
	assert_eq(RecommendedPower.rate(80.0, 100.0, _config), RecommendedPower.Rating.HARD)
	assert_eq(RecommendedPower.rate(99.0, 100.0, _config), RecommendedPower.Rating.HARD)
	assert_eq(RecommendedPower.rate(100.0, 100.0, _config), RecommendedPower.Rating.FAIR)
	assert_eq(RecommendedPower.rate(129.0, 100.0, _config), RecommendedPower.Rating.FAIR)
	assert_eq(RecommendedPower.rate(130.0, 100.0, _config), RecommendedPower.Rating.EASY)


func test_the_config_checks_its_values() -> void:
	assert_eq(_config.validate(), [] as Array[String])

	_config.hard_below = 0.5
	assert_string_contains(" ".join(_config.validate()), "hard_below")
	_config.hard_below = 1.0
	_config.mode = RecommendedPowerConfig.Mode.CURVE
	assert_string_contains(" ".join(_config.validate()), "curve fehlt")
	_config.mode = RecommendedPowerConfig.Mode.TABLE
	assert_string_contains(" ".join(_config.validate()), "table ist leer")


func test_the_assessment_of_the_real_game_rates_the_default_character_on_tier_one() -> void:
	var content := SaveFixture.load_content()
	var reference_stats := CharacterStats.compute_final_stats([], {}, content)

	var assessment := TierAssessment.assess(
		content.dungeon,
		content.dungeon.get_first_dungeon(),
		1,
		reference_stats,
		reference_stats,
		content.character_config
	)

	assert_eq(assessment.player.power, 100.0)
	assert_eq(assessment.recommended_power, 100.0)
	assert_eq(assessment.rating, RecommendedPower.Rating.FAIR)

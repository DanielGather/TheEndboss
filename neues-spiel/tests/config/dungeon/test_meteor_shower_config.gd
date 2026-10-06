extends GutTest

# Portiert aus meteorshower.config.ts (METEOR_SHOWER_CONFIG, TheIdle, features/dungeon/config/),
# ohne TS-Test (die Referenz hat keinen). Die freischaltbare Fähigkeit "Meteorschauer":
# vorgewarnte Flächenschläge in Spielernähe. Der Schaden ist ein Vielfaches des Basiswerts von
# `attack_damage` (`base_damage_factor`, Referenz: `STAT_RANGES.attackDamage.default * 1.5`,
# Regel 9). Config-Test nach Regel 8 plus die Werte der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/meteor_shower_config.tres"


func _problems_of(config: MeteorShowerConfig) -> String:
	return " ".join(config.validate())


func test_all_meteor_shower_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, MeteorShowerConfig)

	assert_gt(all_configs.size(), 0, "Keine MeteorShowerConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as MeteorShowerConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# METEOR_SHOWER_CONFIG: baseDamage = Basiswert mal 1,5; spawnIntervalMs 2500,
	# warningDurationMs 1500, activeDurationMs 200; radiusPx 120, strikesPerSpawn 2,
	# maxConcurrentStrikes 12; radiusAroundPlayerPx 1000, maxOverlapFraction 0.25;
	# warningColor 0xffaa00, activeColor 0xff2200.
	var config := load(CONFIG_PATH) as MeteorShowerConfig
	assert_not_null(config, "%s lässt sich nicht als MeteorShowerConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.base_damage_factor, 1.5)
	assert_eq(config.spawn_interval_ms, 2500.0)
	assert_eq(config.warning_duration_ms, 1500.0)
	assert_eq(config.active_duration_ms, 200.0)
	assert_eq(config.radius_px, 120.0)
	assert_eq(config.strikes_per_spawn, 2)
	assert_eq(config.max_concurrent_strikes, 12)
	assert_eq(config.spawn_radius_around_player_px, 1000.0)
	assert_eq(config.max_overlap_fraction, 0.25)
	assert_eq(config.warning_color, Color8(0xff, 0xaa, 0x00))
	assert_eq(config.active_color, Color8(0xff, 0x22, 0x00))
	# Im Code von MeteorShowerController.ts: Warnring width 3, alpha 0.7; Einschlag alpha 0.55.
	assert_eq(config.warning_line_width_px, 3.0)
	assert_almost_eq(config.warning_alpha, 0.7, 0.0001)
	assert_almost_eq(config.active_alpha, 0.55, 0.0001)


func test_the_config_has_no_fixed_damage_value() -> void:
	var config := MeteorShowerConfig.new()

	for property_name: String in ["damage", "base_damage", "attack_damage"]:
		assert_false(
			property_name in config, "MeteorShowerConfig darf %s nicht kennen" % property_name
		)


func test_a_default_config_is_valid() -> void:
	assert_eq(MeteorShowerConfig.new().validate(), [] as Array[String])


func test_a_factor_time_or_size_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for property_name: String in [
		"base_damage_factor",
		"spawn_interval_ms",
		"warning_duration_ms",
		"active_duration_ms",
		"radius_px",
		"spawn_radius_around_player_px",
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := MeteorShowerConfig.new()
			config.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(config), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_strikes_per_spawn_and_the_concurrent_limit_need_at_least_one() -> void:
	var config := MeteorShowerConfig.new()
	config.strikes_per_spawn = 0
	assert_string_contains(_problems_of(config), "strikes_per_spawn")

	config = MeteorShowerConfig.new()
	config.max_concurrent_strikes = 0
	assert_string_contains(_problems_of(config), "max_concurrent_strikes muss mindestens 1")


func test_the_concurrent_limit_must_fit_one_spawn() -> void:
	var config := MeteorShowerConfig.new()
	config.strikes_per_spawn = 5
	config.max_concurrent_strikes = 4

	assert_string_contains(_problems_of(config), "max_concurrent_strikes")


func test_the_concurrent_limit_may_equal_one_spawn() -> void:
	var config := MeteorShowerConfig.new()
	config.strikes_per_spawn = 5
	config.max_concurrent_strikes = 5

	assert_eq(config.validate(), [] as Array[String])


func test_the_overlap_fraction_must_lie_between_zero_and_one() -> void:
	for invalid_fraction: float in [-0.1, 1.1, NAN]:
		var config := MeteorShowerConfig.new()
		config.max_overlap_fraction = invalid_fraction

		assert_string_contains(
			_problems_of(config), "max_overlap_fraction", "%s" % invalid_fraction
		)

	for valid_fraction: float in [0.0, 1.0]:
		var config := MeteorShowerConfig.new()
		config.max_overlap_fraction = valid_fraction
		assert_eq(config.validate(), [] as Array[String], "%s" % valid_fraction)


func test_the_drawing_values_are_checked() -> void:
	var thin := MeteorShowerConfig.new()
	thin.warning_line_width_px = 0.0
	assert_string_contains(" ".join(thin.validate()), "warning_line_width_px")
	for property_name: String in ["warning_alpha", "active_alpha"]:
		for invalid_alpha: float in [-0.1, 1.1, NAN]:
			var config := MeteorShowerConfig.new()
			config.set(property_name, invalid_alpha)
			assert_string_contains(" ".join(config.validate()), property_name)

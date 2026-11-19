extends GutTest

# Neu (PRD_Magnet_Pickup 2.1, ohne Vorbild in TheIdle): `MagnetPickupConfig.validate()` lehnt jede
# Regel mit einem absichtlich kaputten Wert ab, dazu die Fragen nach den Sonderwerten 0
# (`has_max_distance`, `has_lifetime`). Die Werte der echten `.tres` und die Prüfung des Rands gegen
# die Welt stehen bei der `DungeonConfig`.


func _build_config() -> MagnetPickupConfig:
	var config := MagnetPickupConfig.new()
	config.motion = LootMotionConfig.new()
	config.texture = EnemySpriteFixture.build_sheet(1)
	return config


func _problems_of(config: MagnetPickupConfig) -> String:
	return " ".join(config.validate())


func test_a_default_config_with_a_motion_is_valid() -> void:
	assert_eq(_build_config().validate(), [] as Array[String])


func test_times_distances_and_the_margin_must_not_be_negative() -> void:
	for property_name: String in [
		"first_spawn_s",
		"edge_margin_px",
		"min_distance_from_player_px",
		"max_distance_from_player_px",
		"lifetime_s",
		"pull_duration_s",
	]:
		for invalid_value: float in [-1.0, NAN, INF]:
			var config := _build_config()
			config.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(config), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_zero_is_allowed_for_the_first_spawn_the_margin_the_lifetime_and_the_pull_duration(
) -> void:
	var config := _build_config()
	config.first_spawn_s = 0.0
	config.edge_margin_px = 0.0
	config.lifetime_s = 0.0
	config.pull_duration_s = 0.0

	assert_eq(config.validate(), [] as Array[String])


func test_the_interval_the_pickup_radius_and_the_speed_factor_must_be_above_zero() -> void:
	for property_name: String in ["interval_s", "pickup_radius_px", "pull_speed_factor"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := _build_config()
			config.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(config), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_at_least_one_magnet_may_lie_on_the_field() -> void:
	var config := _build_config()
	config.max_on_field = 0

	assert_string_contains(_problems_of(config), "max_on_field")


func test_the_minimum_distance_must_be_below_the_maximum() -> void:
	var config := _build_config()
	config.min_distance_from_player_px = 500.0
	config.max_distance_from_player_px = 500.0
	assert_string_contains(_problems_of(config), "min_distance_from_player_px")

	config.max_distance_from_player_px = 500.1
	assert_eq(config.validate(), [] as Array[String])


func test_without_a_maximum_distance_any_minimum_is_valid() -> void:
	var config := _build_config()
	config.max_distance_from_player_px = 0.0
	config.min_distance_from_player_px = 5000.0

	assert_eq(config.validate(), [] as Array[String])


func test_a_missing_motion_and_its_problems_are_reported() -> void:
	var config := _build_config()
	config.motion = null
	assert_string_contains(_problems_of(config), "motion fehlt")

	config.motion = LootMotionConfig.new()
	config.motion.magnet_max_speed = 0.0
	assert_string_contains(_problems_of(config), "motion: magnet_max_speed")


func test_zero_means_no_maximum_distance_and_no_lifetime() -> void:
	var config := _build_config()
	config.max_distance_from_player_px = 0.0
	config.lifetime_s = 0.0
	assert_false(config.has_max_distance())
	assert_false(config.has_lifetime())

	config.max_distance_from_player_px = 0.1
	config.lifetime_s = 0.1
	assert_true(config.has_max_distance())
	assert_true(config.has_lifetime())


func test_a_missing_texture_is_reported() -> void:
	var config := _build_config()
	config.texture = null

	assert_string_contains(_problems_of(config), "texture fehlt")


func test_the_numbers_of_the_look_must_be_above_zero() -> void:
	for property_name: String in [
		"sprite_scale",
		"glow_radius_px",
		"glow_pulse_period_ms",
		"pulse_ring_duration_ms",
		"pulse_ring_max_radius_px",
		"pulse_ring_width_px",
	]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var config := _build_config()
			config.set(property_name, invalid_value)

			assert_string_contains(
				_problems_of(config), property_name, "%s %s" % [property_name, invalid_value]
			)


func test_the_weakest_glow_lies_between_zero_and_one() -> void:
	for invalid_value: float in [-0.1, 1.1, NAN]:
		var config := _build_config()
		config.glow_pulse_min_strength = invalid_value

		assert_string_contains(
			_problems_of(config), "glow_pulse_min_strength", "%s" % invalid_value
		)
	var steady := _build_config()
	steady.glow_pulse_min_strength = 1.0
	assert_eq(steady.validate(), [] as Array[String])


func test_the_collect_text_must_not_be_empty() -> void:
	var config := _build_config()
	config.collect_text = " "

	assert_string_contains(_problems_of(config), "collect_text")

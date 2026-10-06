extends GutTest

# Neu: die Prüfung der beiden Werte, die in EnemyController.ts (TheIdle) Konstanten im Code waren
# und hier in der `DungeonConfig` stehen (Regel 8): die Hysterese beim Abstand-Halten und der Rand,
# hinter dem ein Pfeil verschwindet (beide dürfen 0 sein, nicht negativ und nicht unendlich), dazu
# die Farben, Deckkräfte und die Linienbreite des Hitbox-Debugs.


func test_zero_is_valid_for_both_values() -> void:
	var config := DungeonConfigFixture.build_config()
	config.keep_distance_hysteresis_px = 0.0
	config.arrow_exit_margin_px = 0.0

	assert_eq(config.validate(), [] as Array[String])


func test_a_negative_or_not_finite_value_is_reported_with_its_name() -> void:
	for property_name: String in ["keep_distance_hysteresis_px", "arrow_exit_margin_px"]:
		for invalid_value: float in [-1.0, NAN, INF]:
			var config := DungeonConfigFixture.build_config()
			config.set(property_name, invalid_value)

			assert_string_contains(
				" ".join(config.validate()),
				property_name,
				"%s = %s" % [property_name, invalid_value]
			)


func test_the_debug_values_are_the_constants_of_the_reference() -> void:
	# EnemyController.ts: DEBUG_HITBOX_COLOR 0x00ff00, DEBUG_ANCHOR_COLOR 0xff0000,
	# DEBUG_MUZZLE_COLOR 0xffff00 (je alpha 0.9), DEBUG_LASER_ZONE_COLOR 0xff00ff, Füllung 0.12 und
	# 0.35, Linienbreite 2.
	var config := load("res://src/config/dungeon/dungeon_config.tres") as DungeonConfig

	assert_eq(config.debug_hitbox_color, Color(0.0, 1.0, 0.0, 0.9))
	assert_eq(config.debug_anchor_color, Color(1.0, 0.0, 0.0, 0.9))
	assert_eq(config.debug_muzzle_color, Color(1.0, 1.0, 0.0, 0.9))
	assert_eq(config.debug_laser_zone_color, Color(1.0, 0.0, 1.0, 1.0))
	assert_almost_eq(config.debug_laser_zone_telegraph_alpha, 0.12, 0.0001)
	assert_almost_eq(config.debug_laser_zone_active_alpha, 0.35, 0.0001)
	assert_eq(config.debug_line_width_px, 2.0)


func test_debug_alphas_outside_zero_to_one_and_a_line_width_of_zero_are_reported() -> void:
	for property_name: String in [
		"debug_laser_zone_telegraph_alpha", "debug_laser_zone_active_alpha"
	]:
		for invalid_alpha: float in [-0.1, 1.1, NAN]:
			var config := DungeonConfigFixture.build_config()
			config.set(property_name, invalid_alpha)
			assert_string_contains(" ".join(config.validate()), property_name)
	var thin := DungeonConfigFixture.build_config()
	thin.debug_line_width_px = 0.0
	assert_string_contains(" ".join(thin.validate()), "debug_line_width_px")

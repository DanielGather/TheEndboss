extends GutTest

# Neu: die Prüfung der beiden Werte, die in EnemyController.ts (TheIdle) Konstanten im Code waren
# und hier in der `DungeonConfig` stehen (Regel 8): die Hysterese beim Abstand-Halten und der Rand,
# hinter dem ein Pfeil verschwindet. Beide dürfen 0 sein, nicht negativ und nicht unendlich.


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

extends GutTest

# Die Prüfungen von `WarlockVisualConfig.validate()` zu Lebensleiste, Debug und dem Zauber (Regel
# 8); Körper und Clips stehen in `test_warlock_visual_config_validation.gd`, die Werte der Referenz
# in `test_warlock_visual_config.gd`. Jede Prüfung bekommt einen Test, der die Config gezielt kaputt
# macht: Grenzwerte (genau 0, genau am Rand des Bildes) gelten, einen Schritt dahinter nicht.


func _problems_of(config: WarlockVisualConfig) -> String:
	return " ".join(config.validate())


func test_a_missing_health_bar_is_reported() -> void:
	var config := WarlockFixture.build_visual_config()
	config.health_bar = null

	assert_string_contains(_problems_of(config), "health_bar fehlt")


func test_a_problem_of_the_health_bar_is_reported_with_its_name() -> void:
	var config := WarlockFixture.build_visual_config()
	config.health_bar.width = 0.0

	assert_string_contains(_problems_of(config), "health_bar: width")


func test_a_debug_line_width_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_width: float in [0.0, -2.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.debug_line_width_px = invalid_width

		assert_string_contains(_problems_of(config), "debug_line_width_px", "%s" % invalid_width)


func test_a_cast_release_frame_outside_the_cast_is_rejected_but_the_ends_are_valid() -> void:
	# Der Zauber hat 6 Bilder.
	for invalid_frame: int in [0, -1, 7]:
		var config := WarlockFixture.build_visual_config()
		config.cast_release_frame = invalid_frame

		assert_string_contains(_problems_of(config), "cast_release_frame", "%d" % invalid_frame)

	for valid_frame: int in [1, 6]:
		var config := WarlockFixture.build_visual_config()
		config.cast_release_frame = valid_frame
		assert_eq(config.validate(), [] as Array[String], "%d" % valid_frame)

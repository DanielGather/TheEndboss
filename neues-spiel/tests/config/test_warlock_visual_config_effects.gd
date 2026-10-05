extends GutTest

# Die Prüfungen von `WarlockVisualConfig.validate()` zu Geschoss, Welle, Feuersäulen, Lebensleiste,
# Debug und den ungenutzten Werten (Regel 8); Körper und Clips stehen in
# `test_warlock_visual_config_validation.gd`, die Werte der Referenz in
# `test_warlock_visual_config.gd`. Jede Prüfung bekommt einen Test, der die Config gezielt kaputt
# macht: Grenzwerte (genau 0, genau am Rand des Bildes) gelten, einen Schritt dahinter nicht.


func _problems_of(config: WarlockVisualConfig) -> String:
	return " ".join(config.validate())


func test_a_projectile_scale_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_scale: float in [0.0, -3.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.projectile_scale = invalid_scale

		assert_string_contains(_problems_of(config), "projectile_scale", "%s" % invalid_scale)


func test_a_projectile_pivot_outside_the_frame_is_rejected() -> void:
	for invalid_pivot: Vector2 in [Vector2(-0.5, 48.0), Vector2(49.5, 100.5), Vector2(NAN, 48.0)]:
		var config := WarlockFixture.build_visual_config()
		config.projectile_pivot_px = invalid_pivot

		assert_string_contains(_problems_of(config), "projectile_pivot_px", "%s" % invalid_pivot)


func test_a_projectile_rotation_that_is_not_finite_is_rejected() -> void:
	for invalid_degrees: float in [NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.projectile_rotation_offset_deg = invalid_degrees

		assert_string_contains(
			_problems_of(config), "projectile_rotation_offset_deg", "%s" % invalid_degrees
		)


func test_a_missing_wave_sheet_is_reported() -> void:
	var config := WarlockFixture.build_visual_config()
	config.wave_sheet = null

	assert_string_contains(_problems_of(config), "wave_sheet fehlt")


func test_a_wave_frame_outside_the_sheet_is_rejected_but_the_ends_are_valid() -> void:
	# Das Sheet hat 9 Bilder.
	for invalid_frame: int in [0, -1, 10]:
		var config := WarlockFixture.build_visual_config()
		config.wave_frame = invalid_frame

		assert_string_contains(_problems_of(config), "wave_frame", "%d" % invalid_frame)

	for valid_frame: int in [1, 9]:
		var config := WarlockFixture.build_visual_config()
		config.wave_frame = valid_frame
		assert_eq(config.validate(), [] as Array[String], "%d" % valid_frame)


func test_a_wave_source_rect_outside_the_frame_or_without_size_is_rejected() -> void:
	for invalid_rect: Rect2i in [
		Rect2i(48, 8, 0, 50),
		Rect2i(48, 8, 3, 0),
		Rect2i(-1, 8, 3, 50),
		Rect2i(48, -1, 3, 50),
		Rect2i(98, 8, 3, 50),
		Rect2i(48, 51, 3, 50)
	]:
		var config := WarlockFixture.build_visual_config()
		config.wave_source_rect = invalid_rect

		assert_string_contains(_problems_of(config), "wave_source_rect", "%s" % invalid_rect)


func test_a_wave_source_rect_reaching_exactly_the_edge_is_valid() -> void:
	for edge_rect: Rect2i in [Rect2i(97, 8, 3, 50), Rect2i(48, 50, 3, 50), Rect2i(0, 0, 100, 100)]:
		var config := WarlockFixture.build_visual_config()
		config.wave_source_rect = edge_rect

		assert_eq(config.validate(), [] as Array[String], "%s" % edge_rect)


func test_a_wave_rotation_that_is_not_finite_is_rejected() -> void:
	for invalid_degrees: float in [NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.wave_rotation_offset_deg = invalid_degrees

		assert_string_contains(
			_problems_of(config), "wave_rotation_offset_deg", "%s" % invalid_degrees
		)


func test_a_glow_alpha_outside_zero_to_one_is_rejected_but_the_ends_are_valid() -> void:
	for invalid_alpha: float in [-0.1, 1.1, NAN]:
		var config := WarlockFixture.build_visual_config()
		config.wave_glow_alpha = invalid_alpha

		assert_string_contains(_problems_of(config), "wave_glow_alpha", "%s" % invalid_alpha)

	for valid_alpha: float in [0.0, 1.0]:
		var config := WarlockFixture.build_visual_config()
		config.wave_glow_alpha = valid_alpha
		assert_eq(config.validate(), [] as Array[String], "%s" % valid_alpha)


func test_a_glow_width_factor_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_factor: float in [0.0, -1.8, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.wave_glow_width_factor = invalid_factor

		assert_string_contains(
			_problems_of(config), "wave_glow_width_factor", "%s" % invalid_factor
		)


func test_a_pillar_scale_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_scale: float in [0.0, -3.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.pillar_scale = invalid_scale

		assert_string_contains(_problems_of(config), "pillar_scale", "%s" % invalid_scale)


func test_a_pillar_anchor_outside_the_frame_is_rejected() -> void:
	for invalid_anchor: Vector2 in [Vector2(-1.0, 54.5), Vector2(49.5, 101.0), Vector2(49.5, NAN)]:
		var config := WarlockFixture.build_visual_config()
		config.pillar_anchor_px = invalid_anchor

		assert_string_contains(_problems_of(config), "pillar_anchor_px", "%s" % invalid_anchor)


func test_a_pillar_radius_of_zero_below_zero_or_not_finite_is_rejected_per_axis() -> void:
	for invalid_radius: float in [0.0, -5.0, NAN, INF]:
		var wide := WarlockFixture.build_visual_config()
		wide.pillar_hitbox_radius_x_px = invalid_radius
		var tall := WarlockFixture.build_visual_config()
		tall.pillar_hitbox_radius_y_px = invalid_radius

		assert_string_contains(
			_problems_of(wide), "pillar_hitbox_radius_x_px", "%s" % invalid_radius
		)
		assert_string_contains(
			_problems_of(tall), "pillar_hitbox_radius_y_px", "%s" % invalid_radius
		)


func test_a_pillar_hitbox_offset_that_is_not_finite_is_rejected() -> void:
	var config := WarlockFixture.build_visual_config()
	config.pillar_hitbox_offset_px = Vector2(0.0, NAN)

	assert_string_contains(_problems_of(config), "pillar_hitbox_offset_px")


func test_a_pillar_hitbox_multiplier_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_multiplier: float in [0.0, -1.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.pillar_hitbox_multiplier = invalid_multiplier

		assert_string_contains(
			_problems_of(config), "pillar_hitbox_multiplier", "%s" % invalid_multiplier
		)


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

extends GutTest

# Die Prüfungen von `WarlockVisualConfig.validate()` zu Körper, Hitbox und Clips (Regel 8);
# Geschoss, Welle, Säulen und der Rest stehen in `test_warlock_visual_config_effects.gd`, die Werte
# der Referenz und die echten Sheets in `test_warlock_visual_config.gd`. Jede Prüfung bekommt einen
# Test, der die Config gezielt kaputt macht: Grenzwerte (genau 0, genau am Rand des Bildes) gelten,
# einen Schritt dahinter nicht.


func _problems_of(config: WarlockVisualConfig) -> String:
	return " ".join(config.validate())


func test_a_valid_config_is_valid() -> void:
	assert_eq(WarlockFixture.build_visual_config().validate(), [] as Array[String])


func test_a_frame_size_of_zero_or_below_is_rejected_on_its_own() -> void:
	for invalid_size: int in [0, -100]:
		var config := WarlockFixture.build_visual_config()
		config.frame_size = invalid_size

		var problems := config.validate()

		assert_eq(problems.size(), 1, "%d" % invalid_size)
		assert_string_contains(" ".join(problems), "frame_size")


func test_a_scale_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_scale: float in [0.0, -5.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.scale = invalid_scale

		assert_string_contains(_problems_of(config), "scale muss", "%s" % invalid_scale)


func test_an_anchor_outside_the_frame_or_not_finite_is_rejected_but_the_edge_is_valid() -> void:
	for invalid_anchor: Vector2 in [
		Vector2(-1.0, 46.0),
		Vector2(50.0, -1.0),
		Vector2(101.0, 46.0),
		Vector2(50.0, 101.0),
		Vector2(NAN, 46.0)
	]:
		var config := WarlockFixture.build_visual_config()
		config.anchor_px = invalid_anchor

		assert_string_contains(_problems_of(config), "anchor_px", "%s" % invalid_anchor)

	for edge_anchor: Vector2 in [Vector2(0.0, 0.0), Vector2(100.0, 100.0)]:
		var config := WarlockFixture.build_visual_config()
		config.anchor_px = edge_anchor
		assert_eq(config.validate(), [] as Array[String], "%s" % edge_anchor)


func test_a_stationary_threshold_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_threshold: float in [-1.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.stationary_speed_threshold = invalid_threshold

		assert_string_contains(
			_problems_of(config), "stationary_speed_threshold", "%s" % invalid_threshold
		)

	var exact := WarlockFixture.build_visual_config()
	exact.stationary_speed_threshold = 0.0
	assert_eq(exact.validate(), [] as Array[String])


func test_a_hitbox_radius_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_radius: float in [0.0, -11.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.hitbox_radius_px = invalid_radius

		assert_string_contains(_problems_of(config), "hitbox_radius_px", "%s" % invalid_radius)


func test_a_hitbox_offset_that_is_not_finite_is_rejected() -> void:
	var config := WarlockFixture.build_visual_config()
	config.hitbox_offset_px = Vector2(INF, 0.0)

	assert_string_contains(_problems_of(config), "hitbox_offset_px")


func test_a_hurt_cooldown_below_zero_or_not_finite_is_rejected_but_zero_is_valid() -> void:
	for invalid_cooldown: float in [-1.0, NAN, INF]:
		var config := WarlockFixture.build_visual_config()
		config.hurt_cooldown_ms = invalid_cooldown

		assert_string_contains(_problems_of(config), "hurt_cooldown_ms", "%s" % invalid_cooldown)

	var exact := WarlockFixture.build_visual_config()
	exact.hurt_cooldown_ms = 0.0
	assert_eq(exact.validate(), [] as Array[String])


func test_a_missing_clip_is_reported_by_name() -> void:
	for clip_name: String in [
		"walk",
		"cast",
		"hurt",
		"death",
		"projectile",
		"pillar_warning",
		"pillar_damage",
		"pillar_fade_out"
	]:
		var config := WarlockFixture.build_visual_config()
		config.set(clip_name, null)

		assert_string_contains(_problems_of(config), "%s fehlt" % clip_name, clip_name)


func test_a_problem_of_a_clip_is_reported_with_the_name_of_the_clip() -> void:
	# Bild 9 gibt es im Sheet des Laufens (8 Bilder) nicht.
	var config := WarlockFixture.build_visual_config()
	config.walk.frames = [1, 9] as Array[int]

	assert_string_contains(_problems_of(config), "walk: frames[1]")


func test_an_effect_clip_is_checked_against_its_sheet_too() -> void:
	var config := WarlockFixture.build_visual_config()
	config.pillar_damage.frames = [4, 10] as Array[int]

	assert_string_contains(_problems_of(config), "pillar_damage: frames[1]")

extends GutTest

# Zu `radius` in warlock.behavior.ts sowie `warlockPillarEllipse` und `warlockWaveObb` in
# warlock.visuals.ts (TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die
# Erwartung von Hand aus den Werten der Referenz gerechnet: Boss-Radius 11 * 5 = 55, Säulen-Ellipse
# 14 * 3 = 42 mal 5 * 3 = 15, Welle mit Dicke 9 (halbe Dicke 4,5) und Länge 60 (halbe Länge 30).
# Dazu eine Abweichung der Referenz: Der Versatz der Boss-Hitbox wirkt hier (NOTES.md).


func test_the_boss_hitbox_is_the_radius_times_the_scale_around_the_position() -> void:
	var visual := WarlockFixture.build_visual_config()

	var hitbox := WarlockShapes.get_boss_hitbox(Vector2(900.0, 500.0), visual)

	assert_eq(hitbox.center, Vector2(900.0, 500.0))
	assert_eq(hitbox.radius, 55.0)


func test_the_boss_radius_is_the_radius_times_the_scale() -> void:
	assert_eq(WarlockShapes.get_boss_radius(WarlockFixture.build_visual_config()), 55.0)


func test_the_boss_radius_follows_radius_and_scale_of_the_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_radius_px = 20.0
	visual.scale = 2.0

	assert_eq(WarlockShapes.get_boss_radius(visual), 40.0)
	assert_eq(WarlockShapes.get_boss_hitbox(Vector2.ZERO, visual).radius, 40.0)


func test_the_boss_hitbox_offset_is_scaled_and_added() -> void:
	# Versatz (2, -3) mal Skalierung 5 = (10, -15).
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_offset_px = Vector2(2.0, -3.0)

	var hitbox := WarlockShapes.get_boss_hitbox(Vector2(900.0, 500.0), visual)

	assert_eq(hitbox.center, Vector2(910.0, 485.0))


func test_the_pillar_ellipse_is_the_radii_times_the_scale_around_the_zone() -> void:
	# 14 * 3 = 42 und 5 * 3 = 15, Mittelpunkt auf der Ringmitte der Zone.
	var ellipse := WarlockShapes.get_pillar_ellipse(
		Vector2(300.0, 400.0), WarlockFixture.build_visual_config()
	)

	assert_eq(ellipse.center, Vector2(300.0, 400.0))
	assert_eq(ellipse.radius_x, 42.0)
	assert_eq(ellipse.radius_y, 15.0)


func test_the_pillar_multiplier_scales_both_radii_but_not_the_center() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.pillar_hitbox_multiplier = 2.0

	var ellipse := WarlockShapes.get_pillar_ellipse(Vector2(300.0, 400.0), visual)

	assert_eq(ellipse.radius_x, 84.0)
	assert_eq(ellipse.radius_y, 30.0)
	assert_eq(ellipse.center, Vector2(300.0, 400.0))


func test_the_pillar_offset_is_scaled_by_the_pillar_scale_only() -> void:
	# Versatz (1, 2) mal Skalierung 3 = (3, 6); der Multiplikator 2 ändert den Versatz nicht.
	var visual := WarlockFixture.build_visual_config()
	visual.pillar_hitbox_offset_px = Vector2(1.0, 2.0)
	visual.pillar_hitbox_multiplier = 2.0

	var ellipse := WarlockShapes.get_pillar_ellipse(Vector2(300.0, 400.0), visual)

	assert_eq(ellipse.center, Vector2(303.0, 406.0))


func test_the_pillar_ellipse_follows_the_scale_of_the_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.pillar_scale = 1.0

	var ellipse := WarlockShapes.get_pillar_ellipse(Vector2.ZERO, visual)

	assert_eq(ellipse.radius_x, 14.0)
	assert_eq(ellipse.radius_y, 5.0)


func test_the_wave_box_halves_thickness_and_length() -> void:
	var box := WarlockShapes.get_wave_obb(
		Vector2(100.0, 200.0),
		0.5,
		60.0,
		WarlockFixture.build_gameplay_config().wave,
		WarlockFixture.build_visual_config()
	)

	assert_eq(box.center, Vector2(100.0, 200.0))
	assert_eq(box.half_thickness_px, 4.5)
	assert_eq(box.half_length_px, 30.0)
	assert_eq(box.rotation_rad, 0.5)


func test_the_wave_box_grows_with_the_current_length() -> void:
	var box := WarlockShapes.get_wave_obb(
		Vector2.ZERO,
		0.0,
		600.0,
		WarlockFixture.build_gameplay_config().wave,
		WarlockFixture.build_visual_config()
	)

	assert_eq(box.half_length_px, 300.0)
	assert_eq(box.half_thickness_px, 4.5)


func test_the_wave_padding_is_added_to_both_halves() -> void:
	var wave := WarlockFixture.build_gameplay_config().wave
	wave.hitbox_padding_px = 2.0

	var box := WarlockShapes.get_wave_obb(
		Vector2.ZERO, 0.0, 60.0, wave, WarlockFixture.build_visual_config()
	)

	assert_eq(box.half_thickness_px, 6.5)
	assert_eq(box.half_length_px, 32.0)


func test_a_negative_wave_padding_shrinks_the_box() -> void:
	var wave := WarlockFixture.build_gameplay_config().wave
	wave.hitbox_padding_px = -1.5

	var box := WarlockShapes.get_wave_obb(
		Vector2.ZERO, 0.0, 60.0, wave, WarlockFixture.build_visual_config()
	)

	assert_eq(box.half_thickness_px, 3.0)
	assert_eq(box.half_length_px, 28.5)


func test_the_wave_rotation_offset_of_the_visuals_is_added_in_degrees() -> void:
	# Flugwinkel 0,5 rad plus 90° = 0,5 + PI / 2.
	var visual := WarlockFixture.build_visual_config()
	visual.wave_rotation_offset_deg = 90.0

	var box := WarlockShapes.get_wave_obb(
		Vector2.ZERO, 0.5, 60.0, WarlockFixture.build_gameplay_config().wave, visual
	)

	assert_almost_eq(box.rotation_rad, 0.5 + PI / 2.0, 0.000001)

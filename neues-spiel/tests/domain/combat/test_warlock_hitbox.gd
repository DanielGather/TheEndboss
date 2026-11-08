extends GutTest

# Portiert aus warlockHitbox.test.ts (TheIdle), 7 Tests (circleIntersectsObb 3 stehen jetzt in
# test_obb_collision.gd): circleIntersectsEllipse 3, lerp 1, applyGrowthCurve 3. `lerp` ist in
# Godot `lerpf`; der Test hält die Zahlen der Referenz fest. Dazu Zusätze (beide Achsen der
# Ellipse, Radius des Kreises). Erwartete Werte von Hand gerechnet (siehe je Test).


func _pillar_ellipse() -> EllipseShape:
	return EllipseShape.create(Vector2.ZERO, 14.0, 5.0)


func _circle(x: float, y: float, radius: float) -> CircleHitbox:
	return CircleHitbox.create(Vector2(x, y), radius)


# --- circleIntersectsEllipse (Referenz: 3) ---


func test_ellipse_hits_at_the_ellipse_center() -> void:
	assert_true(WarlockHitbox.circle_intersects_ellipse(_circle(0.0, 0.0, 1.0), _pillar_ellipse()))


func test_ellipse_hits_right_at_the_edge_along_the_major_axis() -> void:
	assert_true(WarlockHitbox.circle_intersects_ellipse(_circle(14.0, 0.0, 0.0), _pillar_ellipse()))


func test_ellipse_misses_well_outside_the_ellipse() -> void:
	assert_false(
		WarlockHitbox.circle_intersects_ellipse(_circle(100.0, 100.0, 5.0), _pillar_ellipse())
	)


# --- lerp (Referenz: 1, in Godot `lerpf`) ---


func test_lerpf_interpolates_linearly_between_start_and_end() -> void:
	assert_eq(lerpf(60.0, 400.0, 0.0), 60.0)
	assert_eq(lerpf(60.0, 400.0, 1.0), 400.0)
	assert_eq(lerpf(60.0, 400.0, 0.5), 230.0)


# --- applyGrowthCurve (Referenz: 3) ---


func test_growth_curve_passes_fractions_through_unchanged_for_linear() -> void:
	var linear := WarlockHitbox.GrowthCurve.LINEAR

	assert_almost_eq(WarlockHitbox.apply_growth_curve(0.3, linear), 0.3, 0.000001)


func test_growth_curve_clamps_out_of_range_fractions_to_zero_to_one() -> void:
	var linear := WarlockHitbox.GrowthCurve.LINEAR

	assert_eq(WarlockHitbox.apply_growth_curve(-1.0, linear), 0.0)
	assert_eq(WarlockHitbox.apply_growth_curve(2.0, linear), 1.0)


func test_growth_curve_front_loads_growth_for_ease_out() -> void:
	var ease_out := WarlockHitbox.GrowthCurve.EASE_OUT

	var eased := WarlockHitbox.apply_growth_curve(0.5, ease_out)

	assert_gt(eased, 0.5)
	assert_almost_eq(WarlockHitbox.apply_growth_curve(0.0, ease_out), 0.0, 0.000001)
	assert_almost_eq(WarlockHitbox.apply_growth_curve(1.0, ease_out), 1.0, 0.000001)


# --- Zusätze ---


func test_ease_out_follows_one_minus_the_squared_rest() -> void:
	# 1 - (1 - 0.25)^2 = 0.4375, 1 - (1 - 0.75)^2 = 0.9375.
	var ease_out := WarlockHitbox.GrowthCurve.EASE_OUT

	assert_almost_eq(WarlockHitbox.apply_growth_curve(0.25, ease_out), 0.4375, 0.000001)
	assert_almost_eq(WarlockHitbox.apply_growth_curve(0.75, ease_out), 0.9375, 0.000001)


func test_ease_out_clamps_out_of_range_fractions_too() -> void:
	var ease_out := WarlockHitbox.GrowthCurve.EASE_OUT

	assert_eq(WarlockHitbox.apply_growth_curve(-1.0, ease_out), 0.0)
	assert_eq(WarlockHitbox.apply_growth_curve(2.0, ease_out), 1.0)


func test_the_circle_radius_widens_the_ellipse_along_both_axes() -> void:
	# Mit Radius 3 reicht die Ellipse 14 + 3 = 17 nach rechts und 5 + 3 = 8 nach oben.
	var ellipse := _pillar_ellipse()

	assert_true(WarlockHitbox.circle_intersects_ellipse(_circle(17.0, 0.0, 3.0), ellipse))
	assert_false(WarlockHitbox.circle_intersects_ellipse(_circle(17.1, 0.0, 3.0), ellipse))
	assert_true(WarlockHitbox.circle_intersects_ellipse(_circle(0.0, 8.0, 3.0), ellipse))
	assert_false(WarlockHitbox.circle_intersects_ellipse(_circle(0.0, 8.1, 3.0), ellipse))


func test_the_ellipse_uses_its_own_radius_on_each_axis() -> void:
	# (9,9 / 14)^2 + (3,5 / 5)^2 = 0,5001 + 0,49 = 0,9901 liegt in der Ellipse; (10,5 / 14)^2 +
	# (3,6 / 5)^2 = 0,5625 + 0,5184 = 1,0809 liegt außerhalb. Mit vertauschten Halbachsen wäre es
	# umgekehrt.
	var ellipse := _pillar_ellipse()

	assert_true(WarlockHitbox.circle_intersects_ellipse(_circle(9.9, 3.5, 0.0), ellipse))
	assert_false(WarlockHitbox.circle_intersects_ellipse(_circle(10.5, 3.6, 0.0), ellipse))


func test_the_ellipse_is_moved_with_its_center() -> void:
	var moved := EllipseShape.create(Vector2(200.0, 300.0), 14.0, 5.0)

	assert_true(WarlockHitbox.circle_intersects_ellipse(_circle(214.0, 300.0, 0.0), moved))
	assert_false(WarlockHitbox.circle_intersects_ellipse(_circle(14.0, 0.0, 0.0), moved))


func test_the_shapes_keep_their_values() -> void:
	var box := ObbShape.create(Vector2(1.0, 2.0), 0.5, 3.0, 4.0)
	var ellipse := EllipseShape.create(Vector2(5.0, 6.0), 7.0, 8.0)

	assert_eq(box.center, Vector2(1.0, 2.0))
	assert_eq(box.rotation_rad, 0.5)
	assert_eq(box.half_thickness_px, 3.0)
	assert_eq(box.half_length_px, 4.0)
	assert_eq(ellipse.center, Vector2(5.0, 6.0))
	assert_eq(ellipse.radius_x, 7.0)
	assert_eq(ellipse.radius_y, 8.0)

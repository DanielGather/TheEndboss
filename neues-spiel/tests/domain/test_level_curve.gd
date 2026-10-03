extends GutTest

# Portiert aus leveling.test.ts (TheIdle), 6 Tests. Die Zusätze unten (Grenzen, Fortschrittsanteil,
# Formelwerte) haben keine TS-Vorlage.
#
# Unterschied zur Referenz: Dort gibt es nebenbei eine DEFAULT_CURVE, die jeder Skill ohne eigene
# Kurve bekam. Hier hat jeder Skill seine Kurve in der SkillConfig; die 99-Level-Formelkurve bleibt
# als `LevelCurve.default_curve()` erhalten, weil die Tests sie als Vergleich brauchen.

const CLOSE_ENOUGH: float = 0.0001

# build_formula_curve


func test_formula_curve_reproduces_the_original_99_level_curve() -> void:
	var curve := LevelCurve.build_formula_curve(99)

	assert_eq(curve.max_level, 99)
	assert_eq(curve.xp_to_reach_level(1), 0)
	assert_eq(curve.xp_to_reach_level(2), 50)  # floor(50 * 1^1.4)


func test_default_curve_is_the_99_level_formula_curve() -> void:
	assert_eq(LevelCurve.default_curve().max_level, 99)


# build_table_curve


func test_table_curve_derives_max_level_and_cumulative_thresholds_from_explicit_steps() -> void:
	var curve := LevelCurve.build_table_curve([20, 30, 45])

	assert_eq(curve.max_level, 4)
	assert_eq(curve.xp_to_reach_level(1), 0)
	assert_eq(curve.xp_to_reach_level(2), 20)
	assert_eq(curve.xp_to_reach_level(3), 50)
	assert_eq(curve.xp_to_reach_level(4), 95)


func test_table_curve_never_reports_a_level_above_its_own_max_level() -> void:
	var curve := LevelCurve.build_table_curve([20, 30])

	assert_eq(curve.level_for_xp(1_000_000), curve.max_level)
	assert_null(curve.xp_for_next_level(curve.max_level))


func test_table_curve_does_not_affect_the_default_curve() -> void:
	var table_curve := LevelCurve.build_table_curve([20, 30, 45])

	assert_eq(table_curve.level_for_xp(95), 4)
	assert_ne(LevelCurve.default_curve().level_for_xp(95), 4)  # gegen die Standardkurve gerechnet


# apply_xp with a custom curve


func test_apply_xp_levels_up_using_the_supplied_curves_thresholds_not_the_default_one() -> void:
	var curve := LevelCurve.build_table_curve([20, 30, 45])

	var application := curve.apply_xp(0, 1, 25)

	assert_eq(application.new_level, 2)
	assert_true(application.leveled_up)


# Zusätze


func test_apply_xp_keeps_the_level_below_the_next_threshold() -> void:
	var curve := LevelCurve.build_table_curve([20, 30, 45])

	var application := curve.apply_xp(0, 1, 19)

	assert_eq(application.new_xp, 19)
	assert_eq(application.new_level, 1)
	assert_false(application.leveled_up)


func test_apply_xp_can_skip_several_levels_at_once() -> void:
	var curve := LevelCurve.build_table_curve([20, 30, 45])

	var application := curve.apply_xp(10, 1, 90)

	assert_eq(application.new_xp, 100)
	assert_eq(application.new_level, 4)
	assert_true(application.leveled_up)


func test_levels_outside_the_range_are_clamped() -> void:
	var curve := LevelCurve.build_table_curve([20, 30])

	assert_eq(curve.xp_to_reach_level(0), 0)
	assert_eq(curve.xp_to_reach_level(99), 50)


func test_xp_for_next_level_is_the_threshold_of_the_following_level() -> void:
	var curve := LevelCurve.build_table_curve([20, 30, 45])

	assert_eq(curve.xp_for_next_level(1), 20)
	assert_eq(curve.xp_for_next_level(3), 95)


func test_progress_fraction_is_the_way_from_this_level_to_the_next() -> void:
	var curve := LevelCurve.build_table_curve([20, 30, 45])

	assert_almost_eq(curve.xp_progress_fraction(10, 1), 0.5, CLOSE_ENOUGH)
	assert_almost_eq(curve.xp_progress_fraction(20, 2), 0.0, CLOSE_ENOUGH)
	assert_almost_eq(curve.xp_progress_fraction(35, 2), 0.5, CLOSE_ENOUGH)


func test_progress_fraction_is_full_at_the_max_level() -> void:
	var curve := LevelCurve.build_table_curve([20, 30, 45])

	assert_almost_eq(curve.xp_progress_fraction(500, 4), 1.0, CLOSE_ENOUGH)


func test_formula_curve_follows_floor_of_50_times_level_to_the_power_of_1_4() -> void:
	# Erwartet aus den Schritten 50, 131, 232, 348 in smelting.config.ts (TheIdle), kumuliert.
	var curve := LevelCurve.build_formula_curve(99)

	assert_eq(curve.xp_to_reach_level(2), 50)
	assert_eq(curve.xp_to_reach_level(3), 181)
	assert_eq(curve.xp_to_reach_level(4), 413)
	assert_eq(curve.xp_to_reach_level(5), 761)

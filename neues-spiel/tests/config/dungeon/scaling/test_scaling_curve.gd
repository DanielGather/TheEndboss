extends GutTest

# Neu (PRD_Dungeon_Skalierung 5 und Akzeptanzkriterium 1): `evaluate` aller vier Kurven-Arten mit
# Grenzen, Tabellen-Interpolation bei Kommazahlen und beiden `beyond`-Varianten, dazu die Prüfungen
# von `validate()`. Erwartete Werte aus den Formeln des PRD nachgerechnet, nicht aus dem Code.

const TOLERANCE: float = 0.0001


func test_no_scaling_is_always_one() -> void:
	var curve := NoScalingCurve.new()

	for x: float in [0.0, 1.0, 7.5, 1000.0]:
		assert_eq(curve.evaluate(x), 1.0, "x = %s" % x)


func test_linear_is_one_plus_per_step_times_x() -> void:
	var curve := ScalingFixture.build_linear(0.05)

	assert_almost_eq(curve.evaluate(0.0), 1.0, TOLERANCE)
	assert_almost_eq(curve.evaluate(10.0), 1.5, TOLERANCE)
	assert_almost_eq(curve.evaluate(2.5), 1.125, TOLERANCE, "Kommazahl (Zeit in Minuten)")


func test_linear_with_a_negative_step_gets_weaker() -> void:
	assert_almost_eq(ScalingFixture.build_linear(-0.1).evaluate(3.0), 0.7, TOLERANCE)


func test_exponential_is_the_factor_to_the_power_of_x() -> void:
	var curve := ScalingFixture.build_exponential(1.18)

	assert_almost_eq(curve.evaluate(0.0), 1.0, TOLERANCE)
	assert_almost_eq(curve.evaluate(1.0), 1.18, TOLERANCE)
	# Stufe 10 (x = 9): 1,18 hoch 9, laut PRD "ca. x4,43".
	assert_almost_eq(curve.evaluate(9.0), 4.4355, 0.001)


func test_the_limits_cap_the_result_of_every_kind() -> void:
	var linear := ScalingFixture.build_linear(0.05, 1.3)
	assert_almost_eq(linear.evaluate(100.0), 1.3, TOLERANCE, "max")
	linear.min_multiplier = 1.1
	assert_almost_eq(linear.evaluate(0.0), 1.1, TOLERANCE, "min")

	var exponential := ScalingFixture.build_exponential(2.0)
	exponential.max_multiplier = 8.0
	assert_almost_eq(exponential.evaluate(10.0), 8.0, TOLERANCE)


func test_a_table_gives_the_entry_of_a_whole_number() -> void:
	var curve := ScalingFixture.build_table([1.0, 2.0, 4.0] as Array[float])

	assert_eq(curve.evaluate(0.0), 1.0)
	assert_eq(curve.evaluate(1.0), 2.0)
	assert_eq(curve.evaluate(2.0), 4.0)


func test_a_table_interpolates_linearly_between_entries_for_a_fraction() -> void:
	var curve := ScalingFixture.build_table([1.0, 2.0, 4.0] as Array[float])

	assert_almost_eq(curve.evaluate(0.5), 1.5, TOLERANCE)
	assert_almost_eq(curve.evaluate(1.5), 3.0, TOLERANCE)
	assert_almost_eq(curve.evaluate(1.25), 2.5, TOLERANCE)


func test_beyond_the_table_clamp_keeps_the_last_value() -> void:
	var curve := ScalingFixture.build_table([1.0, 2.0, 4.0] as Array[float])

	assert_eq(curve.evaluate(2.5), 4.0)
	assert_eq(curve.evaluate(100.0), 4.0)


func test_beyond_the_table_extrapolate_continues_with_the_factor_per_step() -> void:
	var curve := ScalingFixture.build_table(
		[1.0, 2.0, 4.0] as Array[float], TableScalingCurve.Beyond.EXTRAPOLATE_LAST, 1.5
	)

	assert_almost_eq(curve.evaluate(2.0), 4.0, TOLERANCE, "genau am letzten Eintrag")
	assert_almost_eq(curve.evaluate(3.0), 6.0, TOLERANCE, "4 mal 1,5")
	assert_almost_eq(curve.evaluate(4.0), 9.0, TOLERANCE, "4 mal 1,5 hoch 2")
	assert_almost_eq(curve.evaluate(2.5), 4.0 * pow(1.5, 0.5), TOLERANCE, "auch mit Kommazahl")


func test_a_table_with_one_entry_is_constant() -> void:
	var curve := ScalingFixture.build_table([3.0] as Array[float])

	assert_eq(curve.evaluate(0.0), 3.0)
	assert_eq(curve.evaluate(5.0), 3.0)


func test_a_table_respects_the_limits() -> void:
	var curve := ScalingFixture.build_table([1.0, 2.0, 4.0] as Array[float])
	curve.max_multiplier = 3.0

	assert_eq(curve.evaluate(2.0), 3.0)


func test_a_negative_x_counts_as_the_start_of_the_table() -> void:
	assert_eq(ScalingFixture.build_table([5.0, 6.0] as Array[float]).evaluate(-1.0), 5.0)


func test_valid_curves_have_no_problems() -> void:
	assert_eq(NoScalingCurve.new().validate(), [] as Array[String])
	assert_eq(ScalingFixture.build_linear(0.05, 1.5).validate(), [] as Array[String])
	assert_eq(ScalingFixture.build_exponential(1.18).validate(), [] as Array[String])
	assert_eq(
		ScalingFixture.build_table([1.0, 2.0] as Array[float]).validate(), [] as Array[String]
	)


func test_min_above_max_or_nan_is_reported() -> void:
	var curve := ScalingFixture.build_linear(0.1, 1.0)
	curve.min_multiplier = 2.0
	assert_string_contains(" ".join(curve.validate()), "min_multiplier")

	curve.min_multiplier = NAN
	assert_false(curve.validate().is_empty())


func test_an_exponential_factor_of_zero_or_below_is_reported() -> void:
	for invalid_factor: float in [0.0, -1.0, NAN, INF]:
		var curve := ScalingFixture.build_exponential(invalid_factor)

		assert_string_contains(" ".join(curve.validate()), "factor", "Faktor %s" % invalid_factor)


func test_a_linear_step_that_is_not_finite_is_reported() -> void:
	assert_string_contains(" ".join(ScalingFixture.build_linear(INF).validate()), "per_step")


func test_an_empty_table_or_a_non_finite_entry_is_reported() -> void:
	var curve := ScalingFixture.build_table([] as Array[float])
	assert_string_contains(" ".join(curve.validate()), "values ist leer")

	curve = ScalingFixture.build_table([1.0, NAN] as Array[float])
	assert_string_contains(" ".join(curve.validate()), "values[1]")


func test_the_extrapolate_factor_is_only_checked_when_it_is_used() -> void:
	var curve := ScalingFixture.build_table([1.0] as Array[float])
	curve.extrapolate_factor = 0.0
	assert_eq(curve.validate(), [] as Array[String], "bei CLAMP ohne Bedeutung")

	curve.beyond = TableScalingCurve.Beyond.EXTRAPOLATE_LAST
	assert_string_contains(" ".join(curve.validate()), "extrapolate_factor")

extends GutTest


func _build_range(default_value: float, min_value: float, max_value: float) -> StatRange:
	var stat_range := StatRange.new()
	stat_range.default_value = default_value
	stat_range.min_value = min_value
	stat_range.max_value = max_value
	return stat_range


func test_range_with_cap_is_valid() -> void:
	assert_eq(_build_range(400.0, 50.0, 600.0).validate(), [] as Array[String])


func test_range_without_cap_is_valid() -> void:
	# INF heißt "kein Cap" (Leben, Schaden).
	assert_eq(_build_range(100.0, 1.0, INF).validate(), [] as Array[String])


func test_new_range_defaults_to_no_cap() -> void:
	assert_eq(StatRange.new().max_value, INF)


func test_min_above_max_is_reported() -> void:
	var problems := _build_range(1.0, 5.0, 2.0).validate()

	assert_eq(problems.size(), 2, "min > max und Basiswert außerhalb: %s" % [problems])
	assert_string_contains(problems[0], "min_value")


func test_default_below_min_is_reported() -> void:
	var problems := _build_range(0.5, 1.0, INF).validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "default_value")


func test_default_above_max_is_reported() -> void:
	var problems := _build_range(2.0, 0.0, 1.0).validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "default_value")


func test_default_may_sit_exactly_on_the_limits() -> void:
	assert_true(_build_range(1.0, 1.0, 5.0).validate().is_empty())
	assert_true(_build_range(5.0, 1.0, 5.0).validate().is_empty())


func test_values_that_are_not_numbers_are_reported() -> void:
	assert_eq(_build_range(NAN, 0.0, 1.0).validate().size(), 1)
	assert_eq(_build_range(0.5, NAN, 1.0).validate().size(), 1)
	assert_eq(_build_range(0.5, 0.0, NAN).validate().size(), 1)


func test_infinite_default_or_min_is_reported() -> void:
	assert_eq(_build_range(INF, 0.0, INF).validate().size(), 1)
	assert_eq(_build_range(0.5, -INF, 1.0).validate().size(), 1)

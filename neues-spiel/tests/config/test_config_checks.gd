extends GutTest

# Neu, ohne TS-Vorlage: die wiederkehrenden Zahlenprüfungen der Config-Resources (die Referenz
# prüft in jeder `validate*`-Funktion einzeln). Jede Funktion meldet NAN und INF wie einen
# falschen Bereich; die Meldung nennt den Namen des Felds und den Wert.


func test_positive_accepts_numbers_above_zero() -> void:
	assert_eq(ConfigChecks.find_positive_problems("radius_px", 0.001), [] as Array[String])
	assert_eq(ConfigChecks.find_positive_problems("radius_px", 220.0), [] as Array[String])


func test_positive_rejects_zero_negative_and_not_finite_values() -> void:
	for invalid_value: float in [0.0, -1.0, NAN, INF, -INF]:
		var problems := ConfigChecks.find_positive_problems("radius_px", invalid_value)

		assert_eq(problems.size(), 1, "%s" % invalid_value)
		assert_string_contains(problems[0], "radius_px")


func test_the_message_of_a_problem_names_the_value() -> void:
	var problems := ConfigChecks.find_positive_problems("radius_px", -4.5)

	assert_string_contains(problems[0], "-4.5")


func test_non_negative_accepts_zero_and_above() -> void:
	assert_eq(ConfigChecks.find_non_negative_problems("fade_ms", 0.0), [] as Array[String])
	assert_eq(ConfigChecks.find_non_negative_problems("fade_ms", 12.5), [] as Array[String])


func test_non_negative_rejects_negative_and_not_finite_values() -> void:
	for invalid_value: float in [-0.001, NAN, INF]:
		var problems := ConfigChecks.find_non_negative_problems("fade_ms", invalid_value)

		assert_eq(problems.size(), 1, "%s" % invalid_value)
		assert_string_contains(problems[0], "fade_ms")


func test_range_accepts_both_borders_and_the_inside() -> void:
	for valid_value: float in [0.0, 0.5, 1.0]:
		assert_eq(
			ConfigChecks.find_range_problems("chance", valid_value, 0.0, 1.0),
			[] as Array[String],
			"%s" % valid_value
		)


func test_range_rejects_values_beyond_the_borders_and_not_finite_values() -> void:
	for invalid_value: float in [-0.001, 1.001, NAN, INF]:
		var problems := ConfigChecks.find_range_problems("chance", invalid_value, 0.0, 1.0)

		assert_eq(problems.size(), 1, "%s" % invalid_value)
		assert_string_contains(problems[0], "chance")


func test_template_accepts_a_text_with_all_placeholders() -> void:
	var problems := ConfigChecks.find_template_problems(
		"hp_format", "HP: {hp} / {max_hp}", PackedStringArray(["hp", "max_hp"])
	)

	assert_eq(problems, [] as Array[String])


func test_template_names_each_missing_placeholder() -> void:
	var problems := ConfigChecks.find_template_problems(
		"hp_format", "HP: {hp}", PackedStringArray(["hp", "max_hp"])
	)

	assert_eq(problems, ['hp_format braucht den Platzhalter "{max_hp}".'] as Array[String])


func test_template_rejects_an_empty_text_once() -> void:
	var problems := ConfigChecks.find_template_problems("title", "  ", PackedStringArray(["level"]))

	assert_eq(problems, ["title darf nicht leer sein."] as Array[String])

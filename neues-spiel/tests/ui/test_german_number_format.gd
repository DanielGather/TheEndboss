extends GutTest

# Portiert aus AccountStatsPanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür):
# `formatTotal` ist `Math.round(total).toLocaleString("de-DE")`, also eine ganze Zahl mit Punkt als
# Tausendertrenner ("1.234.567"). `Math.round` rundet .5 immer nach oben (-12,5 wird -12), siehe
# PATTERNS.md, Abschnitt 7.


func test_a_small_number_has_no_separator() -> void:
	assert_eq(GermanNumberFormat.format_whole_number(0.0), "0")
	assert_eq(GermanNumberFormat.format_whole_number(7.0), "7")
	assert_eq(GermanNumberFormat.format_whole_number(999.0), "999")


func test_thousands_are_separated_by_a_dot() -> void:
	assert_eq(GermanNumberFormat.format_whole_number(1000.0), "1.000")
	assert_eq(GermanNumberFormat.format_whole_number(12345.0), "12.345")
	assert_eq(GermanNumberFormat.format_whole_number(1234567.0), "1.234.567")
	assert_eq(GermanNumberFormat.format_whole_number(100000.0), "100.000")


func test_the_number_is_rounded_like_math_round() -> void:
	assert_eq(GermanNumberFormat.format_whole_number(480.4), "480")
	assert_eq(GermanNumberFormat.format_whole_number(480.5), "481", "ein halbes wird aufgerundet")
	assert_eq(GermanNumberFormat.format_whole_number(999.5), "1.000", "die Rundung vor dem Trennen")


func test_a_negative_number_keeps_its_minus() -> void:
	assert_eq(GermanNumberFormat.format_whole_number(-1234.0), "-1.234")
	assert_eq(GermanNumberFormat.format_whole_number(-12.5), "-12", "Math.round(-12.5) ist -12")


func test_a_whole_number_input_works_as_well() -> void:
	assert_eq(GermanNumberFormat.format_whole_number(17), "17")

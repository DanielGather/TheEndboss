extends GutTest

# Neu (PRD Damage-Meter A5, Etappe 5): Zahlen im Meter sind kompakt und deutsch: ganz mit
# Tausenderpunkt bis 9.999, darüber „12,3 Tsd.“ und „1,2 Mio.“ (eine Nachkommastelle unter 100,
# darüber ganz). Rundet eine Zahl über die Grenze, steht sie in der nächsten Einheit („1 Mio.“ statt
# „1.000 Tsd.“). Anteil in ganzen Prozent, „+ N weitere“ passend zur Zahl.

var _config: DamageMeterConfig


func before_each() -> void:
	_config = DamageMeterConfig.new()


func _amount(value: float) -> String:
	return DamageMeterTexts.format_amount(value, _config)


func test_small_numbers_are_whole_with_a_thousands_point() -> void:
	assert_eq(_amount(0.0), "0")
	assert_eq(_amount(999.4), "999")
	assert_eq(_amount(999.95), "1.000")
	assert_eq(_amount(9876.0), "9.876")


func test_from_ten_thousand_the_numbers_are_in_thousands() -> void:
	assert_eq(_amount(12345.0), "12,3 Tsd.")
	assert_eq(_amount(10000.0), "10 Tsd.")
	assert_eq(_amount(9999.5), "10 Tsd.")
	assert_eq(_amount(123456.0), "123 Tsd.")


func test_a_number_rounding_up_to_a_thousand_thousands_is_a_million() -> void:
	assert_eq(_amount(999950.0), "1 Mio.")


func test_millions_have_one_decimal_below_a_hundred() -> void:
	assert_eq(_amount(1234567.0), "1,2 Mio.")
	assert_eq(_amount(1234567890.0), "1.235 Mio.")


func test_the_share_is_a_whole_percent_of_the_total() -> void:
	assert_eq(DamageMeterTexts.format_share(1.0, 3.0, _config), "33 %")
	assert_eq(DamageMeterTexts.format_share(5.0, 0.0, _config), "0 %")


func test_more_rows_match_the_count() -> void:
	assert_eq(DamageMeterTexts.format_more(1, _config), "+ 1 weitere Quelle")
	assert_eq(DamageMeterTexts.format_more(3, _config), "+ 3 weitere Quellen")


func test_the_total_dps_uses_the_compact_number() -> void:
	assert_eq(DamageMeterTexts.format_total_dps(12345.0, _config), "12,3 Tsd. DPS")


func test_small_rates_keep_one_decimal() -> void:
	# Auswertung (Etappe 6): DPS und HPS unter 100 mit einer Nachkommastelle, sonst wie Schaden.
	assert_eq(DamageMeterTexts.format_rate(0.0, _config), "0")
	assert_eq(DamageMeterTexts.format_rate(3.44, _config), "3,4")
	assert_eq(DamageMeterTexts.format_rate(12.0, _config), "12")
	assert_eq(DamageMeterTexts.format_rate(99.96, _config), "100")
	assert_eq(DamageMeterTexts.format_rate(169.23, _config), "169")
	assert_eq(DamageMeterTexts.format_rate(12345.0, _config), "12,3 Tsd.")

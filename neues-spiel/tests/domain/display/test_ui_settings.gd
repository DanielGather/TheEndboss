extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung 3): Die UI-Größe als Wertobjekt. Sie bleibt in den
# Grenzen der `InterfaceConfig`, rundet auf deren Schrittweite und übersteht kaputte Werte der
# Einstellungsdatei (dann gilt der Standard).


func _config() -> InterfaceConfig:
	var config := InterfaceConfig.new()
	config.min_percent = 75
	config.max_percent = 130
	config.step_percent = 5
	config.default_percent = 100
	return config


func test_a_value_inside_the_limits_stays() -> void:
	assert_eq(UiSettings.create(85, _config()).scale_percent, 85)


func test_a_value_outside_the_limits_is_clamped() -> void:
	assert_eq(UiSettings.create(50, _config()).scale_percent, 75)
	assert_eq(UiSettings.create(200, _config()).scale_percent, 130)


func test_a_value_between_two_steps_rounds_to_the_nearest_step() -> void:
	assert_eq(UiSettings.create(87, _config()).scale_percent, 85)
	assert_eq(UiSettings.create(88, _config()).scale_percent, 90)


func test_the_dictionary_form_survives_a_round_trip() -> void:
	var settings := UiSettings.create(115, _config())

	var reloaded := UiSettings.from_dict(settings.to_dict(), _config())

	assert_eq(reloaded.scale_percent, 115)


func test_a_missing_value_becomes_the_default() -> void:
	assert_eq(UiSettings.from_dict({}, _config()).scale_percent, 100)


func test_a_broken_value_becomes_the_default() -> void:
	for broken_value: Variant in ["groß", NAN, INF, null, [90]]:
		var stored_settings := {"scale_percent": broken_value}

		assert_eq(
			UiSettings.from_dict(stored_settings, _config()).scale_percent, 100, str(broken_value)
		)


func test_a_stored_value_outside_the_limits_is_clamped() -> void:
	assert_eq(UiSettings.from_dict({"scale_percent": 300}, _config()).scale_percent, 130)


func test_a_float_from_the_file_is_read_as_whole_percent() -> void:
	assert_eq(UiSettings.from_dict({"scale_percent": 95.0}, _config()).scale_percent, 95)

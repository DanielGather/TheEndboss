extends GutTest

# Portiert aus den `healthBar`-Blöcken von player.config.ts (PLAYER_CONFIG) und warlock.config.ts
# (WARLOCK_CONFIG) in TheIdle: die dezente Lebensleiste über einer Figur. Beide Blöcke haben
# dieselben Felder, hier sind sie eine Klasse. `backgroundColor` und `backgroundAlpha` der Referenz
# sind eine `Color` mit Alpha. Eine `HealthBarConfig` steht als Sub-Resource in den Configs von
# Spieler und Boss (kein eigenes `.tres`); die Werte der echten Configs prüfen deren Tests
# (`test_player_combat_config.gd`).


func _build_valid_config() -> HealthBarConfig:
	var config := HealthBarConfig.new()
	config.width = 50.0
	config.height = 6.0
	config.offset_y = 50.0
	config.corner_radius = 3.0
	config.background_color = Color(0.0, 0.0, 0.0, 0.35)
	config.fill_color = Color8(0xb3, 0x3a, 0x3a)
	return config


func test_a_valid_config_has_no_problems() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_the_defaults_are_the_values_of_the_player_in_the_reference() -> void:
	# PLAYER_CONFIG.healthBar: width 50, height 6, offsetY 50, cornerRadius 3, backgroundColor
	# 0x000000 mit backgroundAlpha 0.35, fillColor 0xb33a3a.
	var config := HealthBarConfig.new()

	assert_eq(config.width, 50.0)
	assert_eq(config.height, 6.0)
	assert_eq(config.offset_y, 50.0)
	assert_eq(config.corner_radius, 3.0)
	assert_eq(config.background_color, Color(0.0, 0.0, 0.0, 0.35))
	assert_eq(config.fill_color, Color8(0xb3, 0x3a, 0x3a))


func test_a_width_or_height_that_is_not_positive_is_rejected() -> void:
	for invalid_value: float in [0.0, -4.0, NAN]:
		var narrow := _build_valid_config()
		narrow.width = invalid_value
		var flat := _build_valid_config()
		flat.height = invalid_value

		assert_string_contains(" ".join(narrow.validate()), "width", "width %s" % invalid_value)
		assert_string_contains(" ".join(flat.validate()), "height", "height %s" % invalid_value)


func test_a_negative_corner_radius_is_rejected() -> void:
	var config := _build_valid_config()
	config.corner_radius = -1.0

	assert_string_contains(" ".join(config.validate()), "corner_radius")


func test_a_corner_radius_of_zero_is_valid() -> void:
	var config := _build_valid_config()
	config.corner_radius = 0.0

	assert_eq(config.validate(), [] as Array[String])


func test_an_offset_that_is_not_a_number_is_rejected() -> void:
	var config := _build_valid_config()
	config.offset_y = NAN

	assert_string_contains(" ".join(config.validate()), "offset_y")


func test_the_value_is_off_by_default() -> void:
	assert_false(HealthBarConfig.new().shows_value)


func test_a_font_size_below_one_is_rejected() -> void:
	var config := _build_valid_config()
	config.value_font_size_px = 0

	assert_string_contains(" ".join(config.validate()), "value_font_size_px")


func test_a_negative_outline_size_is_rejected() -> void:
	var config := _build_valid_config()
	config.value_outline_size_px = -1

	assert_string_contains(" ".join(config.validate()), "value_outline_size_px")

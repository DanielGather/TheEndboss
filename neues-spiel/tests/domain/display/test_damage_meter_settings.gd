extends GutTest

# Neu (PRD Damage-Meter A5, E11, Etappe 5): Sichtbarkeit und Lage des Live-Meters gehören zu den
# Einstellungen des Geräts. Die Lage ist ein Anteil des freien Platzes (0–1), immer in den Grenzen;
# `from_dict` ist nachsichtig: Fehlende oder kaputte Werte werden zum Standard der Config (eine alte
# Einstellungsdatei ohne diese Felder lädt ohne Fehler).


func _config() -> DamageMeterConfig:
	var config := DamageMeterConfig.new()
	config.default_visible = true
	config.default_anchor = Vector2(1.0, 0.0)
	return config


func test_the_default_comes_from_the_config() -> void:
	var config := _config()
	config.default_visible = false
	config.default_anchor = Vector2(0.25, 0.75)

	var settings := DamageMeterSettings.create_default(config)

	assert_false(settings.is_shown)
	assert_eq(settings.anchor, Vector2(0.25, 0.75))


func test_the_anchor_is_clamped_into_zero_to_one() -> void:
	var settings := DamageMeterSettings.create(true, Vector2(-0.5, 1.7))

	assert_eq(settings.anchor, Vector2(0.0, 1.0))


func test_with_shown_and_with_anchor_keep_the_other_value() -> void:
	var settings := DamageMeterSettings.create(true, Vector2(0.3, 0.4))

	var hidden := settings.with_shown(false)
	var moved := settings.with_anchor(Vector2(0.6, 0.1))

	assert_false(hidden.is_shown)
	assert_eq(hidden.anchor, Vector2(0.3, 0.4))
	assert_true(moved.is_shown)
	assert_eq(moved.anchor, Vector2(0.6, 0.1))
	assert_true(settings.is_shown, "das Original bleibt")


func test_to_dict_and_from_dict_give_the_same_settings() -> void:
	var settings := DamageMeterSettings.create(false, Vector2(0.2, 0.9))

	var read_back := DamageMeterSettings.from_dict(settings.to_dict(), _config())

	assert_false(read_back.is_shown)
	assert_almost_eq(read_back.anchor.x, 0.2, 0.0001)
	assert_almost_eq(read_back.anchor.y, 0.9, 0.0001)


func test_missing_fields_become_the_defaults_of_the_config() -> void:
	var read_back := DamageMeterSettings.from_dict({}, _config())

	assert_true(read_back.is_shown)
	assert_eq(read_back.anchor, Vector2(1.0, 0.0))


func test_broken_values_become_the_defaults_of_the_config() -> void:
	var stored := {"shown": "ja", "anchor_x": NAN, "anchor_y": "oben"}

	var read_back := DamageMeterSettings.from_dict(stored, _config())

	assert_true(read_back.is_shown)
	assert_eq(read_back.anchor, Vector2(1.0, 0.0))


func test_a_stored_anchor_outside_the_limits_is_clamped() -> void:
	var read_back := DamageMeterSettings.from_dict({"anchor_x": 3, "anchor_y": -2}, _config())

	assert_eq(read_back.anchor, Vector2(1.0, 0.0))

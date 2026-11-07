extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.4, Etappe 4): Texte und Maße der Anzeige in der
# `QualityConfig`: Namensformat, Zeilen im Infokasten, Randstärke und Glanz des Kunstwerks.

const QUALITY_CONFIG_PATH: String = "res://src/config/crafting/quality_config.tres"


func _valid_config() -> QualityConfig:
	return (load(QUALITY_CONFIG_PATH) as QualityConfig).duplicate(true) as QualityConfig


func test_the_real_config_has_the_display_values() -> void:
	var config := load(QUALITY_CONFIG_PATH) as QualityConfig

	assert_eq(config.name_with_quality_format, "{item} ({quality})")
	assert_eq(config.tooltip_quality_format, "Qualität: {quality} (+{percent} %)")
	assert_eq(config.tooltip_effect_format, "Kunstwerk-Effekt: {effect}")
	assert_eq(config.grid_border_width_px, 2)
	assert_eq(config.artwork_glow_alpha, 0.35)
	assert_eq(config.validate(), [] as Array[String])


func test_a_format_without_its_placeholders_is_rejected() -> void:
	var config := _valid_config()
	config.name_with_quality_format = "{item}"
	config.tooltip_quality_format = "Qualität: {quality}"
	config.tooltip_effect_format = "Effekt"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "name_with_quality_format")
	assert_string_contains(problems, "{quality}")
	assert_string_contains(problems, "tooltip_quality_format")
	assert_string_contains(problems, "{percent}")
	assert_string_contains(problems, "tooltip_effect_format")


func test_an_empty_format_is_rejected() -> void:
	var config := _valid_config()
	config.tooltip_effect_format = " "

	assert_string_contains(" ".join(config.validate()), "tooltip_effect_format")


func test_a_border_below_1_pixel_is_rejected() -> void:
	var config := _valid_config()
	config.grid_border_width_px = 0

	assert_string_contains(" ".join(config.validate()), "grid_border_width_px")


func test_a_glow_alpha_outside_0_to_1_is_rejected() -> void:
	var config := _valid_config()
	config.artwork_glow_alpha = 1.5

	assert_string_contains(" ".join(config.validate()), "artwork_glow_alpha")

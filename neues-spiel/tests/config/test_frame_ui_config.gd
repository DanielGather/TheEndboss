extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 9): Die Werte der Rahmen-Darstellung im Inventar (Rand der
# Bonusfelder, Dämpfung im Lager, Leuchten, Vorschau beim Ziehen, Texte) stehen in der
# `FrameUiConfig` und prüfen sich selbst.

const CONFIG_PATH: String = "res://src/config/frame_ui_config.tres"


func _problems_text(config: FrameUiConfig) -> String:
	return "\n".join(config.validate())


func test_the_real_config_is_valid() -> void:
	var config := load(CONFIG_PATH) as FrameUiConfig

	assert_eq(config.validate(), [] as Array[String])


func test_the_defaults_have_the_values_of_the_prd() -> void:
	var config := FrameUiConfig.new()

	assert_eq(config.fill_format % [6, 9], "6 / 9")
	assert_eq(config.complete_fill_format % [9, 9], "9 / 9 ✓")
	assert_eq(config.complete_glow_color, Color("ffc23d"))


func test_a_fraction_outside_zero_to_one_is_rejected() -> void:
	for field_name: String in [
		"bonus_cell_border_alpha", "storage_dim_factor", "glow_min_alpha", "glow_max_alpha"
	]:
		var config := FrameUiConfig.new()
		config.set(field_name, 1.5)

		assert_string_contains(_problems_text(config), field_name)


func test_a_minimum_glow_above_the_maximum_is_rejected() -> void:
	var config := FrameUiConfig.new()
	config.glow_min_alpha = 0.8
	config.glow_max_alpha = 0.2

	assert_string_contains(_problems_text(config), "glow_min_alpha")


func test_a_pulse_without_duration_is_rejected() -> void:
	var config := FrameUiConfig.new()
	config.glow_pulse_duration_s = 0.0

	assert_string_contains(_problems_text(config), "glow_pulse_duration_s")


func test_a_negative_border_or_font_size_is_rejected() -> void:
	var config := FrameUiConfig.new()
	config.bonus_cell_border_px = -1
	config.fill_label_font_size_px = 0

	var text := _problems_text(config)

	assert_string_contains(text, "bonus_cell_border_px")
	assert_string_contains(text, "fill_label_font_size_px")


func test_an_empty_text_is_rejected() -> void:
	for text_name: String in [
		"fill_format",
		"complete_fill_format",
		"tooltip_bonus_cells_format",
		"tooltip_type_format",
		"tooltip_type_bonus_format",
		"tooltip_complete_bonus_format",
		"tooltip_fill_format",
		"tooltip_storage_hint",
		"tooltip_in_frame_format",
		"tooltip_in_frame_complete_format",
		"tooltip_full_grid_format",
	]:
		var config := FrameUiConfig.new()
		config.set(text_name, " ")

		assert_string_contains(_problems_text(config), text_name)

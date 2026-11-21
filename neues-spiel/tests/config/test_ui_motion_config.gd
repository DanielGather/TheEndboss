extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 3, Regel 8): Die `UiMotionConfig` legt fest,
# wie sich die Oberfläche bewegt. Fenster öffnen in gut 0,2 s (ease-out) und schließen schneller,
# damit Schließen nie bremst.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/ui_motion_config.tres"


func test_all_ui_motion_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, UiMotionConfig)

	assert_gt(all_configs.size(), 0, "Keine UiMotionConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as UiMotionConfig).validate(), [] as Array[String], config.resource_path)


func test_windows_open_quickly_and_close_faster() -> void:
	var config := load(CONFIG_PATH) as UiMotionConfig
	assert_not_null(config, "%s lässt sich nicht als UiMotionConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_almost_eq(config.window_open_duration_s, 0.22, 0.0001)
	assert_almost_eq(config.window_close_duration_s, 0.15, 0.0001)
	assert_almost_eq(config.window_start_scale, 0.94, 0.0001)
	assert_lt(config.window_close_duration_s, config.window_open_duration_s)


func test_the_marker_and_pages_move_quickly() -> void:
	var config := load(CONFIG_PATH) as UiMotionConfig

	assert_almost_eq(config.marker_move_duration_s, 0.22, 0.0001)
	assert_almost_eq(config.page_fade_duration_s, 0.2, 0.0001)
	assert_almost_eq(config.page_slide_px, 12.0, 0.0001)


func test_a_negative_page_slide_is_rejected() -> void:
	var config := UiMotionConfig.new()
	config.page_slide_px = -1.0

	assert_string_contains(" ".join(config.validate()), "page_slide_px")


func test_a_negative_duration_is_rejected() -> void:
	for property_name: String in [
		"window_open_duration_s",
		"window_close_duration_s",
		"marker_move_duration_s",
		"page_fade_duration_s",
	]:
		var config := UiMotionConfig.new()
		config.set(property_name, -0.1)

		assert_string_contains(" ".join(config.validate()), property_name)


func test_a_start_scale_outside_zero_to_one_is_rejected() -> void:
	for start_scale: float in [0.0, -0.5, 1.5, NAN]:
		var config := UiMotionConfig.new()
		config.window_start_scale = start_scale

		assert_string_contains(" ".join(config.validate()), "window_start_scale", str(start_scale))

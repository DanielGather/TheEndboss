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


func test_tiles_lift_a_little_and_appear_one_after_another() -> void:
	var config := load(CONFIG_PATH) as UiMotionConfig

	assert_almost_eq(config.tile_hover_scale, 1.03, 0.0001)
	assert_almost_eq(config.tile_hover_duration_s, 0.15, 0.0001)
	assert_almost_eq(config.tile_appear_duration_s, 0.25, 0.0001)
	assert_almost_eq(config.tile_appear_scale, 0.96, 0.0001)
	assert_almost_eq(config.tile_stagger_step_s, 0.06, 0.0001)


func test_a_tile_scale_outside_its_range_is_rejected() -> void:
	var config := UiMotionConfig.new()
	config.tile_hover_scale = 0.9
	config.tile_appear_scale = 1.2

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "tile_hover_scale")
	assert_string_contains(problems, "tile_appear_scale")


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
		"tile_hover_duration_s",
		"tile_appear_duration_s",
		"tile_stagger_step_s",
	]:
		var config := UiMotionConfig.new()
		config.set(property_name, -0.1)

		assert_string_contains(" ".join(config.validate()), property_name)


func test_a_start_scale_outside_zero_to_one_is_rejected() -> void:
	for start_scale: float in [0.0, -0.5, 1.5, NAN]:
		var config := UiMotionConfig.new()
		config.window_start_scale = start_scale

		assert_string_contains(" ".join(config.validate()), "window_start_scale", str(start_scale))


func test_numbers_count_up_briefly() -> void:
	# PRD UI-Überarbeitung 5.4: Zahlen zählen hoch, kurz genug, um nicht zu warten.
	var motion := load(CONFIG_PATH) as UiMotionConfig

	assert_between(motion.count_up_duration_s, 0.3, 1.2)


func test_a_count_up_without_duration_is_rejected() -> void:
	var motion := UiMotionConfig.new()
	motion.count_up_duration_s = 0.0

	assert_string_contains(" ".join(motion.validate()), "count_up_duration_s")


func test_a_flash_is_short_and_brighter_than_normal() -> void:
	var motion := load(CONFIG_PATH) as UiMotionConfig

	assert_between(motion.flash_duration_s, 0.2, 0.8)
	assert_gt(motion.flash_brightness, 1.0)


func test_a_flash_without_duration_or_darker_than_normal_is_rejected() -> void:
	var motion := UiMotionConfig.new()
	motion.flash_duration_s = 0.0
	motion.flash_brightness = 0.5

	var problems := " ".join(motion.validate())

	assert_string_contains(problems, "flash_duration_s")
	assert_string_contains(problems, "flash_brightness")

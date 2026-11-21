extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung 3, Regel 8): Die `InterfaceConfig` legt fest, wie groß
# die Oberfläche ist. 100 % UI-Größe ist der neue, kompaktere Standard (Wunsch von Daniel,
# 21.11.2026: „Die UI-Skalierung muss kleiner sein“); der Regler reicht von 75 bis 130 %.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/interface_config.tres"


func test_all_interface_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, InterfaceConfig)

	assert_gt(all_configs.size(), 0, "Keine InterfaceConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as InterfaceConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_makes_the_interface_a_fifth_smaller() -> void:
	var config := load(CONFIG_PATH) as InterfaceConfig
	assert_not_null(config, "%s lässt sich nicht als InterfaceConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_almost_eq(config.base_content_scale, 0.8, 0.0001)
	assert_eq(config.default_percent, 100)
	assert_eq(config.min_percent, 75)
	assert_eq(config.max_percent, 130)
	assert_eq(config.step_percent, 5)


func test_the_content_scale_is_the_base_times_the_percent() -> void:
	var config := InterfaceConfig.new()
	config.base_content_scale = 0.8

	assert_almost_eq(config.compute_content_scale(100), 0.8, 0.0001)
	assert_almost_eq(config.compute_content_scale(125), 1.0, 0.0001)
	assert_almost_eq(config.compute_content_scale(75), 0.6, 0.0001)


func test_the_content_scale_stays_inside_the_limits() -> void:
	var config := InterfaceConfig.new()
	config.base_content_scale = 0.8
	config.min_percent = 75
	config.max_percent = 130

	assert_almost_eq(config.compute_content_scale(300), 1.04, 0.0001)
	assert_almost_eq(config.compute_content_scale(10), 0.6, 0.0001)


func test_the_default_settings_use_the_default_percent() -> void:
	var config := InterfaceConfig.new()
	config.default_percent = 110

	assert_eq(config.create_default_settings().scale_percent, 110)


func test_a_base_scale_of_zero_or_nan_is_rejected() -> void:
	for base_scale: float in [0.0, -0.5, NAN, INF]:
		var config := InterfaceConfig.new()
		config.base_content_scale = base_scale

		assert_string_contains(" ".join(config.validate()), "base_content_scale", str(base_scale))


func test_a_step_below_one_is_rejected() -> void:
	var config := InterfaceConfig.new()
	config.step_percent = 0

	assert_string_contains(" ".join(config.validate()), "step_percent")


func test_a_minimum_below_one_is_rejected() -> void:
	var config := InterfaceConfig.new()
	config.min_percent = 0

	assert_string_contains(" ".join(config.validate()), "min_percent")


func test_limits_in_the_wrong_order_are_rejected() -> void:
	var config := InterfaceConfig.new()
	config.min_percent = 120
	config.max_percent = 90

	assert_string_contains(" ".join(config.validate()), "max_percent")


func test_a_default_outside_the_limits_is_rejected() -> void:
	var config := InterfaceConfig.new()
	config.default_percent = 200

	assert_string_contains(" ".join(config.validate()), "default_percent")


func test_the_real_config_moves_by_default_and_knows_its_motion() -> void:
	var config := load(CONFIG_PATH) as InterfaceConfig

	assert_false(config.default_reduce_motion)
	assert_not_null(config.motion)
	assert_eq(config.motion.resource_path, "res://src/config/ui_motion_config.tres")


func test_the_default_settings_use_the_default_reduce_motion() -> void:
	var config := InterfaceConfig.new()
	config.default_reduce_motion = true

	assert_true(config.create_default_settings().reduce_motion)


func test_a_missing_motion_is_rejected() -> void:
	var config := InterfaceConfig.new()
	config.motion = null

	assert_string_contains(" ".join(config.validate()), "motion")


func test_problems_of_the_motion_are_reported() -> void:
	var config := InterfaceConfig.new()
	config.motion = UiMotionConfig.new()
	config.motion.window_open_duration_s = -1.0

	assert_string_contains(" ".join(config.validate()), "motion: window_open_duration_s")

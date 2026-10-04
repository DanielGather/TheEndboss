extends GutTest

# Neu, ohne TS-Vorlage: Das Spiel startet im Vollbild und lässt sich mit F11 oder Alt+Enter in ein
# Fenster zurückschalten (Phase 10 "Vollbild", vorgezogen). Wie groß dieses Fenster ist, steht in
# der `DisplayConfig` (Regel 8): ein Bruchteil des nutzbaren Bildschirms, damit es auf jeden
# Bildschirm passt.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus der Wert.

const CONFIG_DIRECTORY: String = "res://src/config"
const DISPLAY_CONFIG_PATH: String = "res://src/config/display_config.tres"


func test_all_display_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DisplayConfig)

	assert_gt(all_configs.size(), 0, "Keine DisplayConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as DisplayConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_uses_four_fifths_of_the_screen() -> void:
	var config := load(DISPLAY_CONFIG_PATH) as DisplayConfig
	assert_not_null(config, "%s lässt sich nicht als DisplayConfig laden" % DISPLAY_CONFIG_PATH)
	if config == null:
		return

	assert_almost_eq(config.windowed_screen_fraction, 0.8, 0.0001)


func test_a_fraction_outside_zero_to_one_is_rejected() -> void:
	for fraction: float in [0.0, -0.5, 1.2, NAN]:
		var config := DisplayConfig.new()
		config.windowed_screen_fraction = fraction

		assert_string_contains(" ".join(config.validate()), "windowed_screen_fraction")


func test_a_fraction_of_one_is_valid() -> void:
	var config := DisplayConfig.new()
	config.windowed_screen_fraction = 1.0

	assert_eq(config.validate(), [] as Array[String])

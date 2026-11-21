extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 6, Regel 8): Symbol und Tooltip des
# Schließen-Knopfs der Fenster (`UiModal`).

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/modal_ui_config.tres"


func test_all_modal_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ModalUiConfig)

	assert_gt(all_configs.size(), 0, "Keine ModalUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as ModalUiConfig).validate(), [] as Array[String], config.resource_path)


func test_the_close_button_has_the_lucide_x_and_a_german_tooltip() -> void:
	var config := load(CONFIG_PATH) as ModalUiConfig

	assert_eq(config.close_icon.resource_path, "res://assets/icons/lucide/x.svg")
	assert_eq(config.close_tooltip, "Schließen")


func test_a_missing_symbol_or_tooltip_is_rejected() -> void:
	var config := ModalUiConfig.new()
	config.close_tooltip = ""

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "close_icon")
	assert_string_contains(problems, "close_tooltip")


func test_the_window_has_a_largest_size() -> void:
	var config := load(CONFIG_PATH) as ModalUiConfig

	assert_gt(config.max_panel_size_px.x, 1200.0)
	assert_gt(config.max_panel_size_px.y, 700.0)


func test_a_largest_size_of_zero_is_rejected() -> void:
	var config := (load(CONFIG_PATH) as ModalUiConfig).duplicate() as ModalUiConfig
	config.max_panel_size_px = Vector2.ZERO

	assert_string_contains(" ".join(config.validate()), "max_panel_size_px")

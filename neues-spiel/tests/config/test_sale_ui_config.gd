extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 4, Regel 8): `SaleUiConfig`.

const CONFIG_DIRECTORY: String = "res://src/config/economy"
const CONFIG_PATH: String = "res://src/config/economy/sale_ui_config.tres"


func test_all_sale_ui_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SaleUiConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as SaleUiConfig).validate(), [] as Array[String], config.resource_path)


func test_an_amount_has_its_thousands_separated() -> void:
	assert_eq((load(CONFIG_PATH) as SaleUiConfig).format_gold(1234), "1.234 Gold")


func test_missing_placeholders_and_icon_are_refused() -> void:
	var config := SaleUiConfig.new()
	config.done_format = "Verkauft"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "done_format")
	assert_string_contains(problems, "coins_icon")

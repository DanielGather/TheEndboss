extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.4, Regel 8): Preise und Zeilen der Ausbauten.

const CONFIG_DIRECTORY: String = "res://src/config/economy"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_all_files_are_valid() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SpaceUpgradeConfig)
	assert_eq(configs.size(), 1)
	for resource in configs:
		var config := resource as SpaceUpgradeConfig
		assert_eq(config.validate(), [] as Array[String], config.resource_path)
		assert_eq(config.find_content_problems(content), [] as Array[String])
		assert_eq(config.bag_prices, [200, 600, 1800] as Array[int])
		assert_eq(config.storage_prices, [300, 700, 1500, 3000, 6000] as Array[int])
	assert_not_null(content.shop_config.space)


func test_bad_values_are_named() -> void:
	var config := SpaceUpgradeConfig.new()
	config.bag_prices = [0] as Array[int]
	config.bag_rows_per_level = 0
	config.bag_price_factors = {"iron_hat": 0.0}

	var problems := " ".join(config.validate())

	for expected: String in ["bag_prices", "storage_prices", "bag_rows_per_level", "iron_hat"]:
		assert_string_contains(problems, expected)
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_eq(config.find_content_problems(content).size(), 1)

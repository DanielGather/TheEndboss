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
		assert_eq(config.storage_prices, [300, 700, 1500, 3000, 50000] as Array[int])
		assert_eq(config.storage_sizes[3], Vector2i(13, 16))
		assert_eq(config.storage_sizes[4], Vector2i(15, 20))
	assert_not_null(content.shop_config.space)


func test_bad_values_are_named() -> void:
	var config := SpaceUpgradeConfig.new()
	config.bag_prices = [0] as Array[int]
	config.bag_rows_per_level = 0
	config.storage_sizes = [Vector2i(15, 20), Vector2i(13, 16)] as Array[Vector2i]
	config.bag_price_factors = {"gear_head": 0.0}

	var problems := " ".join(config.validate())

	var expected_parts: Array[String] = [
		"bag_prices",
		"storage_prices",
		"bag_rows_per_level",
		"storage_sizes[1]",
		"storage_sizes braucht",
		"gear_head",
	]
	for expected in expected_parts:
		assert_string_contains(problems, expected)
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_eq(config.find_content_problems(content).size(), 1)

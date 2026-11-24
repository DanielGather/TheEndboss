extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.4b, Regel 8): Ziele, durch die das aktive Raster wächst.

const CONFIG_DIRECTORY: String = "res://src/config"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_the_goals_are_those_of_the_prd() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var config := content.inventory_grid_config.active_grid_growth

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.find_content_problems(content), [] as Array[String])
	assert_eq(config.boss_ids, ["warlock", "deathknight", "soul_shepherd"] as Array[String])
	assert_eq(config.required_tiers, [1, 4] as Array[int])
	assert_eq(config.rows_per_goal, 1)


func test_all_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ActiveGridGrowthConfig)
	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as ActiveGridGrowthConfig).validate(), [] as Array[String])


func test_bad_values_are_named() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var config := ActiveGridGrowthConfig.new()
	config.required_tiers = [4, 4] as Array[int]
	config.rows_per_goal = 0
	var problems := " ".join(config.validate())
	for expected: String in ["boss_ids", "required_tiers", "rows_per_goal"]:
		assert_string_contains(problems, expected)

	config.boss_ids = ["nope", "warlock"] as Array[String]
	config.required_tiers = [99] as Array[int]
	var content_problems := " ".join(config.find_content_problems(content))
	assert_string_contains(content_problems, "nope")
	assert_string_contains(content_problems, "keine Stufe 99")

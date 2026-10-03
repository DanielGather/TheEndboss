extends GutTest

# Neu, ohne TS-Test: game.config.ts hat in TheIdle keinen. Von den drei Zeitwerten bleibt nur der
# Deckel für ein einzelnes Frame-Delta (maxTickDeltaMs -> max_frame_delta_ms). Tick- und
# Autosave-Intervall entfallen mit dem Idle-Spiel (siehe docs/migration/NOTES.md).

const CONFIG_DIRECTORY: String = "res://src/config"
const GAME_CONFIG_PATH: String = "res://src/config/game_config.tres"


func test_all_game_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, GameConfig)

	assert_gt(configs.size(), 0, "Keine GameConfig-.tres unter %s gefunden" % CONFIG_DIRECTORY)
	for config in configs:
		assert_eq((config as GameConfig).validate(), [] as Array[String], config.resource_path)


func test_game_config_has_the_value_of_the_reference_project() -> void:
	# Erwartung: gameConfig.maxTickDeltaMs = 1000 in TheIdle (shared/game-rules/game.config.ts).
	var config := load(GAME_CONFIG_PATH) as GameConfig
	assert_not_null(config, "%s lässt sich nicht als GameConfig laden" % GAME_CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.max_frame_delta_ms, 1000)


func test_a_non_positive_frame_delta_cap_is_rejected() -> void:
	for invalid_cap: int in [0, -1000]:
		var config := GameConfig.new()
		config.max_frame_delta_ms = invalid_cap

		var problems := config.validate()

		assert_eq(problems.size(), 1, "max_frame_delta_ms %d" % invalid_cap)
		assert_string_contains(problems[0], "max_frame_delta_ms")


func test_the_default_config_is_valid() -> void:
	assert_eq(GameConfig.new().validate(), [] as Array[String])

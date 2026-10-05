extends GutTest

# Portiert aus arena.config.ts (TheIdle, game/arena/), ohne TS-Test (die Referenz hat keinen):
# der feste logische Raum der Boss-Arena. Die Spiellogik rechnet nur in diesen Einheiten, die echte
# Fenstergröße ist allein Sache der Einpassung (Camera2D-Zoom, Beschluss 12).
# Neu gegenüber der Referenz: `background_color` (0x14161c) und `player_start_bottom_margin` (120).
# In BossGame.ts standen beide fest im Code (`.fill(0x14161c)`, `ARENA_CONFIG.height - 120`), hier
# sind sie Config-Werte (Regel 8).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const ARENA_CONFIG_PATH: String = "res://src/config/arena_config.tres"


func test_all_arena_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ArenaConfig)

	assert_gt(all_configs.size(), 0, "Keine ArenaConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as ArenaConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference() -> void:
	# ARENA_CONFIG: width 1800, height 1013, letterboxColor 0x0a0a0d; Hintergrund 0x14161c.
	var config := load(ARENA_CONFIG_PATH) as ArenaConfig
	assert_not_null(config, "%s lässt sich nicht als ArenaConfig laden" % ARENA_CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.width, 1800.0)
	assert_eq(config.height, 1013.0)
	assert_eq(config.letterbox_color, Color8(0x0a, 0x0a, 0x0d))
	assert_eq(config.background_color, Color8(0x14, 0x16, 0x1c))
	assert_eq(config.player_start_bottom_margin, 120.0)


func test_the_size_is_a_vector_of_width_and_height() -> void:
	var config := ArenaConfig.new()
	config.width = 1800.0
	config.height = 1013.0

	assert_eq(config.get_size(), Vector2(1800.0, 1013.0))


func test_a_size_that_is_not_positive_and_finite_is_rejected() -> void:
	for invalid_size: float in [0.0, -1.0, NAN, INF]:
		var wide := ArenaConfig.new()
		wide.width = invalid_size
		var tall := ArenaConfig.new()
		tall.height = invalid_size

		assert_string_contains(" ".join(wide.validate()), "width", "width %s" % invalid_size)
		assert_string_contains(" ".join(tall.validate()), "height", "height %s" % invalid_size)


func test_the_default_config_is_valid() -> void:
	assert_eq(ArenaConfig.new().validate(), [] as Array[String])


func test_the_player_starts_in_the_middle_above_the_bottom_edge() -> void:
	# BossGame: x = width / 2, y = height - 120: 900 und 1013 - 120 = 893.
	var config := ArenaConfig.new()

	assert_eq(config.get_player_start_position(), Vector2(900.0, 893.0))


func test_the_boss_starts_in_the_middle_of_the_arena() -> void:
	# BossGame.mount: `ARENA_CONFIG.width / 2, ARENA_CONFIG.height / 2`: 900 und 506,5.
	var config := ArenaConfig.new()

	assert_eq(config.get_boss_start_position(), Vector2(900.0, 506.5))


func test_the_boss_start_follows_the_size() -> void:
	var config := ArenaConfig.new()
	config.width = 1000.0
	config.height = 500.0

	assert_eq(config.get_boss_start_position(), Vector2(500.0, 250.0))


func test_the_start_position_follows_size_and_margin() -> void:
	var config := ArenaConfig.new()
	config.width = 1000.0
	config.height = 500.0
	config.player_start_bottom_margin = 50.0

	assert_eq(config.get_player_start_position(), Vector2(500.0, 450.0))


func test_a_margin_below_zero_or_beyond_the_height_is_rejected() -> void:
	for invalid_margin: float in [-1.0, NAN, 1014.0]:
		var config := ArenaConfig.new()
		config.player_start_bottom_margin = invalid_margin

		assert_string_contains(
			" ".join(config.validate()), "player_start_bottom_margin", "%s" % invalid_margin
		)


func test_a_margin_of_zero_or_the_whole_height_is_valid() -> void:
	for valid_margin: float in [0.0, 1013.0]:
		var config := ArenaConfig.new()
		config.player_start_bottom_margin = valid_margin

		assert_eq(config.validate(), [] as Array[String], "%s" % valid_margin)

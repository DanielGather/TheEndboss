extends GutTest

# Neu, ohne TS-Vorlage: die Config des Übungsziels (Debug-Hilfe der Phase 7b): Lage, Größe, Leben
# und Farben eines Kreises in der Arena, an dem sich die Angriffe prüfen lassen, bis es einen Boss
# gibt. Die Werte sind eigene Startwerte (nicht aus der Referenz); der Kreis ist zugleich die
# Hitbox (kein Sprite, deshalb keine getrennten Größen).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Config.

const CONFIG_DIRECTORY: String = "res://src/config"
const PRACTICE_TARGET_CONFIG_PATH: String = "res://src/config/practice_target_config.tres"


func _problems_of(config: PracticeTargetConfig) -> String:
	return " ".join(config.validate())


func test_all_practice_target_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, PracticeTargetConfig)

	assert_gt(all_configs.size(), 0, "Keine PracticeTargetConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as PracticeTargetConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_values_of_the_practice_target() -> void:
	var config := load(PRACTICE_TARGET_CONFIG_PATH) as PracticeTargetConfig
	assert_not_null(
		config, "%s lässt sich nicht als PracticeTargetConfig laden" % PRACTICE_TARGET_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.position, Vector2(900.0, 300.0))
	assert_eq(config.radius, 60.0)
	assert_eq(config.max_hp, 100.0)


func test_the_real_target_lies_inside_the_arena_and_clear_of_the_player_start() -> void:
	var arena := load("res://src/config/arena_config.tres") as ArenaConfig
	var config := load(PRACTICE_TARGET_CONFIG_PATH) as PracticeTargetConfig

	var walkable := ArenaGeometry.get_walkable_rect(config.radius, arena.get_size())
	assert_true(walkable.has_point(config.position), "ganz innerhalb der Arena")
	var distance_to_start := config.position.distance_to(arena.get_player_start_position())
	assert_gt(distance_to_start, config.radius + 100.0, "weit genug vom Start entfernt")


func test_a_default_config_is_valid() -> void:
	assert_eq(PracticeTargetConfig.new().validate(), [] as Array[String])


func test_a_radius_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_radius: float in [0.0, -5.0, NAN, INF]:
		var config := PracticeTargetConfig.new()
		config.radius = invalid_radius

		assert_string_contains(_problems_of(config), "radius", "%s" % invalid_radius)


func test_a_life_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_hp: float in [0.0, -5.0, NAN, INF]:
		var config := PracticeTargetConfig.new()
		config.max_hp = invalid_hp

		assert_string_contains(_problems_of(config), "max_hp", "%s" % invalid_hp)


func test_a_position_that_is_not_finite_is_rejected() -> void:
	var config := PracticeTargetConfig.new()
	config.position = Vector2(NAN, 100.0)

	assert_string_contains(_problems_of(config), "position")


func test_an_outline_width_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_width: float in [0.0, -1.0, NAN]:
		var config := PracticeTargetConfig.new()
		config.outline_width = invalid_width

		assert_string_contains(_problems_of(config), "outline_width", "%s" % invalid_width)

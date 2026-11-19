extends GutTest

# Neu, ohne Vorbild in TheIdle: die Zahlen des Deathknight (Leben, Heilung bei Fehlschuss, Hitbox,
# Körper, Lebensleiste, Debug). Er ist vorerst ein Kreis, der still steht; seine Fähigkeiten kommen
# später, jede mit eigener Gruppe. Heilung wie beim Warlock (2 %, `WarlockGameplayConfig`).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/deathknight_config.tres"


func _valid_config() -> DeathknightConfig:
	var config := DeathknightConfig.new()
	config.health_bar = HealthBarConfig.new()
	config.shield_bar = HealthBarConfig.new()
	config.cast_bar = HealthBarConfig.new()
	config.shield = BossShieldConfig.new()
	config.area_cast = AreaCastConfig.new()
	config.movement = BossMovementConfig.new()
	config.charge = DeathknightChargeConfig.new()
	config.death_grip = DeathGripConfig.new()
	config.frost_nova = FrostNovaConfig.new()
	return config


func _problems_of(config: DeathknightConfig) -> String:
	return " ".join(config.validate())


func test_all_deathknight_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DeathknightConfig)

	assert_gt(all_configs.size(), 0, "Keine DeathknightConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as DeathknightConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_calibrated_values() -> void:
	# PRD Boss2 Etappe 6 (19.11.2026): 350 Leben, Schild 120, Zauber 25 s.
	var config := load(CONFIG_PATH) as DeathknightConfig
	assert_not_null(config, "%s lässt sich nicht als DeathknightConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.max_hp, 350.0)
	assert_eq(config.shield.max_shield, 120.0)
	assert_eq(config.shield.start_shield, 120.0)
	assert_eq(config.area_cast.cast_duration_ms, 25000.0)
	assert_eq(config.miss_heal_percent_of_max_hp, 2.0)
	assert_eq(config.hitbox_radius, 60.0)
	assert_eq(config.body_radius, 60.0)
	assert_not_null(config.health_bar)
	assert_not_null(config.shield)
	assert_not_null(config.shield_bar)
	assert_not_null(config.area_cast)
	assert_not_null(config.cast_bar)


func test_the_hitbox_and_the_visible_body_are_separate_values() -> void:
	# Regel 8: Hitbox-Radius und sichtbare Größe sind bewusst unabhängig.
	var config := _valid_config()

	config.body_radius = 90.0

	assert_eq(config.hitbox_radius, 60.0)
	assert_eq(config.validate(), [] as Array[String])


func test_the_config_has_no_player_values() -> void:
	# Regel 9: Schaden, Krit und Abklingzeit kommen aus den Charakterwerten der Spielfigur.
	var config := DeathknightConfig.new()

	for property_name: String in ["attack_damage", "crit_chance", "cooldown_reduction", "speed"]:
		assert_false(
			property_name in config, "DeathknightConfig darf %s nicht kennen" % property_name
		)


func test_a_default_config_with_a_health_bar_is_valid() -> void:
	assert_eq(_valid_config().validate(), [] as Array[String])


func test_the_life_must_be_finite_and_greater_than_zero() -> void:
	for invalid_hp: float in [0.0, -5.0, INF, NAN]:
		var config := _valid_config()
		config.max_hp = invalid_hp
		assert_string_contains(_problems_of(config), "max_hp", str(invalid_hp))


func test_the_miss_heal_lies_between_0_and_100_percent() -> void:
	for invalid_percent: float in [-1.0, 100.1, NAN]:
		var config := _valid_config()
		config.miss_heal_percent_of_max_hp = invalid_percent
		assert_string_contains(
			_problems_of(config), "miss_heal_percent_of_max_hp", str(invalid_percent)
		)

	for valid_percent: float in [0.0, 100.0]:
		var config := _valid_config()
		config.miss_heal_percent_of_max_hp = valid_percent
		assert_eq(config.validate(), [] as Array[String], str(valid_percent))


func test_the_radii_must_be_finite_and_greater_than_zero() -> void:
	for invalid_radius: float in [0.0, -1.0, INF, NAN]:
		var config := _valid_config()
		config.hitbox_radius = invalid_radius
		assert_string_contains(_problems_of(config), "hitbox_radius", str(invalid_radius))

		config = _valid_config()
		config.body_radius = invalid_radius
		assert_string_contains(_problems_of(config), "body_radius", str(invalid_radius))


func test_the_outline_may_be_zero_but_not_negative() -> void:
	var config := _valid_config()
	config.outline_width = 0.0
	assert_eq(config.validate(), [] as Array[String], "kein Rand")

	config.outline_width = -1.0
	assert_string_contains(_problems_of(config), "outline_width")


func test_the_debug_line_must_be_finite_and_greater_than_zero() -> void:
	for invalid_width: float in [0.0, -2.0, NAN]:
		var config := _valid_config()
		config.debug_line_width = invalid_width
		assert_string_contains(_problems_of(config), "debug_line_width", str(invalid_width))


func test_a_missing_health_bar_is_reported() -> void:
	var config := DeathknightConfig.new()

	assert_string_contains(_problems_of(config), "health_bar fehlt")


func test_a_problem_of_the_health_bar_is_reported_with_its_name() -> void:
	var config := _valid_config()
	config.health_bar.width = 0.0

	assert_string_contains(_problems_of(config), "health_bar: width")


func test_a_missing_shield_or_shield_bar_is_reported() -> void:
	var config := _valid_config()
	config.shield = null
	config.shield_bar = null

	assert_string_contains(_problems_of(config), "shield fehlt")
	assert_string_contains(_problems_of(config), "shield_bar fehlt")


func test_a_problem_of_the_shield_is_reported_with_its_name() -> void:
	var config := _valid_config()
	config.shield.max_shield = -1.0

	assert_string_contains(_problems_of(config), "shield: max_shield")


func test_a_problem_of_the_shield_bar_is_reported_with_its_name() -> void:
	var config := _valid_config()
	config.shield_bar.height = 0.0

	assert_string_contains(_problems_of(config), "shield_bar: height")


func test_the_shield_bar_stands_above_the_health_bar() -> void:
	var config := load(CONFIG_PATH) as DeathknightConfig

	var life_top := config.health_bar.offset_y
	var shield_bottom := config.shield_bar.offset_y - config.shield_bar.height

	assert_gt(config.shield_bar.offset_y, life_top, "höher als die Lebensleiste")
	assert_gte(shield_bottom, life_top, "ohne Überlappung")


func test_a_missing_area_cast_or_cast_bar_is_reported() -> void:
	var config := _valid_config()
	config.area_cast = null
	config.cast_bar = null

	assert_string_contains(_problems_of(config), "area_cast fehlt")
	assert_string_contains(_problems_of(config), "cast_bar fehlt")


func test_a_problem_of_the_area_cast_is_reported_with_its_name() -> void:
	var config := _valid_config()
	config.area_cast.cast_duration_ms = 0.0

	assert_string_contains(_problems_of(config), "area_cast: cast_duration_ms")


func test_a_problem_of_the_cast_bar_is_reported_with_its_name() -> void:
	var config := _valid_config()
	config.cast_bar.width = -1.0

	assert_string_contains(_problems_of(config), "cast_bar: width")


func test_the_cast_bar_stands_above_the_shield_bar() -> void:
	var config := load(CONFIG_PATH) as DeathknightConfig

	var shield_top := config.shield_bar.offset_y
	var cast_bottom := config.cast_bar.offset_y - config.cast_bar.height

	assert_gt(config.cast_bar.offset_y, shield_top)
	assert_gte(cast_bottom, shield_top, "ohne Überlappung")

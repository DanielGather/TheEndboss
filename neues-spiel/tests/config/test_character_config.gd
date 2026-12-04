extends GutTest

const CONFIG_DIRECTORY: String = "res://src/config"
const CHARACTER_CONFIG_PATH: String = "res://src/config/character_config.tres"


func _assert_range(
	stat_range: StatRange, expected_default: float, expected_min: float, expected_max: float
) -> void:
	assert_not_null(stat_range, "Bereich fehlt")
	assert_eq(stat_range.default_value, expected_default, "default_value")
	assert_eq(stat_range.min_value, expected_min, "min_value")
	assert_eq(stat_range.max_value, expected_max, "max_value")


func _build_valid_config() -> CharacterConfig:
	var config := CharacterConfig.new()
	config.max_hp = _build_range(100.0, 1.0, INF)
	config.hp_regen = _build_range(0.0, 0.0, INF)
	config.attack_damage = _build_range(1.0, 0.0, INF)
	config.move_speed = _build_range(400.0, 50.0, 600.0)
	config.crit_chance = _build_range(0.05, 0.0, 1.0)
	config.crit_damage = _build_range(2.0, 1.0, 5.0)
	config.lifesteal = _build_range(0.0, 0.0, 0.5)
	config.cooldown_reduction = _build_range(0.0, 0.0, 0.4)
	config.area_of_effect = _build_range(0.0, 0.0, 2.0)
	config.status_power = _build_range(0.0, 0.0, 2.0)
	config.barrier = _build_range(0.0, 0.0, INF)
	return config


func _build_range(default_value: float, min_value: float, max_value: float) -> StatRange:
	var stat_range := StatRange.new()
	stat_range.default_value = default_value
	stat_range.min_value = min_value
	stat_range.max_value = max_value
	return stat_range


func test_get_range_returns_the_range_of_each_stat() -> void:
	var config := _build_valid_config()

	assert_same(config.get_range(Stats.StatKey.MAX_HP), config.max_hp)
	assert_same(config.get_range(Stats.StatKey.HP_REGEN), config.hp_regen)
	assert_same(config.get_range(Stats.StatKey.ATTACK_DAMAGE), config.attack_damage)
	assert_same(config.get_range(Stats.StatKey.MOVE_SPEED), config.move_speed)
	assert_same(config.get_range(Stats.StatKey.CRIT_CHANCE), config.crit_chance)
	assert_same(config.get_range(Stats.StatKey.CRIT_DAMAGE), config.crit_damage)
	assert_same(config.get_range(Stats.StatKey.LIFESTEAL), config.lifesteal)
	assert_same(config.get_range(Stats.StatKey.COOLDOWN_REDUCTION), config.cooldown_reduction)
	assert_same(config.get_range(Stats.StatKey.AREA_OF_EFFECT), config.area_of_effect)
	assert_same(config.get_range(Stats.StatKey.STATUS_POWER), config.status_power)
	assert_same(config.get_range(Stats.StatKey.BARRIER), config.barrier)


func test_complete_config_is_valid() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_missing_range_is_reported_with_the_stat_name() -> void:
	var config := _build_valid_config()
	config.crit_chance = null

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "CRIT_CHANCE")


func test_invalid_range_is_reported_with_the_stat_name() -> void:
	var config := _build_valid_config()
	config.move_speed = _build_range(400.0, 600.0, 50.0)

	var problems := config.validate()

	assert_gt(problems.size(), 0)
	for problem in problems:
		assert_string_contains(problem, "MOVE_SPEED")


func test_all_character_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, CharacterConfig)

	assert_gt(configs.size(), 0, "Keine CharacterConfig-.tres unter %s gefunden" % CONFIG_DIRECTORY)
	for config in configs:
		assert_eq((config as CharacterConfig).validate(), [] as Array[String], config.resource_path)


func test_character_config_has_the_values_of_the_reference_project() -> void:
	# Erwartete Werte aus STAT_RANGES in TheIdle (features/character/config/character.config.ts).
	# INF steht dort für "max fehlt", also kein Cap.
	var config := load(CHARACTER_CONFIG_PATH) as CharacterConfig
	assert_not_null(config, "%s lässt sich nicht als CharacterConfig laden" % CHARACTER_CONFIG_PATH)
	if config == null:
		return

	_assert_range(config.max_hp, 100.0, 1.0, INF)
	_assert_range(config.hp_regen, 0.0, 0.0, INF)
	_assert_range(config.attack_damage, 1.0, 0.0, INF)
	_assert_range(config.move_speed, 400.0, 50.0, 600.0)
	_assert_range(config.crit_chance, 0.05, 0.0, 1.0)
	_assert_range(config.crit_damage, 2.0, 1.0, 5.0)
	_assert_range(config.lifesteal, 0.0, 0.0, 0.5)
	_assert_range(config.cooldown_reduction, 0.0, 0.0, 0.4)
	# Neu (PRD Elemente und Zustände 8.3): Wirkungsbereich und Zustandsstärke 0 bis 200 %.
	_assert_range(config.area_of_effect, 0.0, 0.0, 2.0)
	_assert_range(config.status_power, 0.0, 0.0, 2.0)
	# Neu (PRD Barriere, Schwarzglut und Verderben 4.1): Barriere ab 0, ohne Obergrenze.
	_assert_range(config.barrier, 0.0, 0.0, INF)

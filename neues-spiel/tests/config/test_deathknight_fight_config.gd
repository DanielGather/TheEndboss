extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight, Abschnitte 2 und 3): Phasen, Bewegung und
# Fähigkeiten des Deathknight in seiner Config. Leben, Schild, Zauber und Leisten:
# test_deathknight_config.gd.

const CONFIG_PATH: String = "res://src/config/deathknight_config.tres"


func _valid_config() -> DeathknightConfig:
	var config := DeathknightConfig.new()
	config.health_bar = HealthBarConfig.new()
	config.shield_bar = HealthBarConfig.new()
	config.cast_bar = HealthBarConfig.new()
	config.shield = BossShieldConfig.new()
	config.area_cast = AreaCastConfig.new()
	config.movement = BossMovementConfig.new()
	return config


func _problems_of(config: DeathknightConfig) -> String:
	return " ".join(config.validate())


func test_the_real_config_chases_in_three_phases() -> void:
	# Tempo 150, Phase 2 ab 75 %, Phase 3 ab 50 % Leben.
	var config := load(CONFIG_PATH) as DeathknightConfig

	assert_eq(config.movement.speed, 150.0)
	assert_eq(config.phase_two_hp_ratio, 0.75)
	assert_eq(config.phase_three_hp_ratio, 0.5)


func test_the_phase_ratios_must_fall_below_one() -> void:
	var config := _valid_config()
	config.phase_three_hp_ratio = 0.8
	assert_string_contains(_problems_of(config), "phase_three_hp_ratio")

	config = _valid_config()
	config.phase_two_hp_ratio = 1.0
	assert_string_contains(_problems_of(config), "phase_two_hp_ratio muss kleiner als 1")


func test_a_missing_or_bad_movement_is_reported() -> void:
	var config := _valid_config()
	config.movement = null
	assert_string_contains(_problems_of(config), "movement fehlt.")

	config = _valid_config()
	config.movement.speed = -1.0
	assert_string_contains(_problems_of(config), "movement: ")

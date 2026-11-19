extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4): Die Ausweich-Prüfung des Deathknight
# rechnet mit der Figur ohne Ausrüstung nach, dass Sturm, Todesstoß und Frostnova auszuweichen
# sind. Die Figur: Tempo 400, Radius 18, Blink 250, Feuerball alle 0,5 s, Arena 1800 × 1013.

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const CONFIG_PATH: String = "res://src/config/deathknight_config.tres"


func _baseline() -> PlayerBaseline:
	return PlayerBaseline.create(400.0, 18.0, 250.0, 0.5, ARENA_SIZE)


## Eine Kopie der echten Config mit eigenen Fähigkeiten (die geladene bleibt unverändert).
func _config() -> DeathknightConfig:
	var config := (load(CONFIG_PATH) as DeathknightConfig).duplicate() as DeathknightConfig
	config.charge = config.charge.duplicate() as DeathknightChargeConfig
	config.death_grip = config.death_grip.duplicate() as DeathGripConfig
	config.frost_nova = config.frost_nova.duplicate() as FrostNovaConfig
	return config


func _problems(config: DeathknightConfig) -> String:
	return " ".join(DeathknightFeasibility.find_problems(config, _baseline()))


func test_the_real_config_can_be_dodged_by_the_naked_character() -> void:
	assert_eq(DeathknightFeasibility.find_problems(_config(), _baseline()), [] as Array[String])


func test_a_charge_too_quick_to_step_aside_is_reported() -> void:
	# (60 + 18) / 0,2 = 390 ist kleiner als das Tempo 400, (60 + 18) / 0,19 = 410,5 nicht.
	var config := _config()
	config.charge.windup_s = 0.2
	assert_eq(_problems(config), "")

	config.charge.windup_s = 0.19

	assert_string_contains(_problems(config), "charge: Der Sturm")


func test_a_strike_too_wide_to_blink_out_is_reported() -> void:
	# 232 + 18 = 250 ist nicht kleiner als die Sprungweite 250.
	var config := _config()
	config.death_grip.strike_radius = 231.0
	assert_eq(_problems(config), "")

	config.death_grip.strike_radius = 232.0

	assert_string_contains(_problems(config), "death_grip: Der Todesstoß")


func test_a_nova_too_wide_to_leave_is_reported() -> void:
	# (260 + 18) / 0,7 = 397,1 ist kleiner als das Tempo 400, (260 + 18) / 0,69 = 402,9 nicht.
	var config := _config()
	config.frost_nova.warning_s = 0.7
	assert_eq(_problems(config), "")

	config.frost_nova.warning_s = 0.69

	assert_string_contains(_problems(config), "frost_nova: Die Frostnova")


func test_switched_off_abilities_are_not_checked() -> void:
	var config := _config()
	config.charge.windup_s = 0.01
	config.charge.enabled = false
	config.death_grip.strike_radius = 500.0
	config.death_grip.enabled = false
	config.frost_nova.warning_s = 0.01
	config.frost_nova.enabled = false

	assert_eq(_problems(config), "")

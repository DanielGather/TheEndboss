extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4): Die Ausweich-Prüfung des Deathknight
# rechnet mit der Figur ohne Ausrüstung nach, dass Sturm, Frostnova und ihre Frostblitze
# auszuweichen sind. Die Figur: Tempo 400, Radius 18, Blink 250, Feuerball alle 0,5 s, Arena
# 1800 × 1013.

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


func test_a_free_circle_too_far_to_reach_is_reported() -> void:
	# 85 % gefroren (festgehalten; echt sind es seit Etappe 13 92 %): Kreis mit Radius 295,06 in einer
	# Ecke, die Figur in der anderen: 1667,4 − 295,06 = 1372,4.
	# 1372,4 / 3,5 = 392,1 ist kleiner als das Tempo 400, 1372,4 / 3,4 = 403,6 nicht.
	var config := _config()
	config.frost_nova.frozen_share = 0.85
	config.frost_nova.warning_s = 3.5
	assert_eq(_problems(config), "")

	config.frost_nova.warning_s = 3.4

	assert_string_contains(_problems(config), "frost_nova: Der freie Kreis")


func test_switched_off_abilities_are_not_checked() -> void:
	var config := _config()
	config.charge.windup_s = 0.01
	config.charge.enabled = false
	config.frost_nova.warning_s = 0.01
	config.frost_nova.bolt_speed = 100000.0
	config.frost_nova.enabled = false

	assert_eq(_problems(config), "")


func test_a_frost_bolt_too_quick_to_step_aside_is_reported() -> void:
	# (18 + 14) / (400 / 4900) = 392 ist kleiner als das Tempo 400, (18 + 14) / (400 / 5000) = 400
	# nicht.
	var config := _config()
	config.frost_nova.bolt_speed = 4900.0
	assert_eq(_problems(config), "")

	config.frost_nova.bolt_speed = 5000.0

	assert_string_contains(_problems(config), "frost_nova: Einem Frostblitz")


func test_a_bolt_distance_beyond_half_the_shorter_side_is_reported() -> void:
	# Die kürzere Seite der Arena ist 1013, die Hälfte 506,5.
	var config := _config()
	config.frost_nova.bolt_min_spawn_distance = 506.5
	assert_eq(_problems(config), "")

	config.frost_nova.bolt_min_spawn_distance = 507.0

	assert_string_contains(_problems(config), "bolt_min_spawn_distance 507.00 ist größer")

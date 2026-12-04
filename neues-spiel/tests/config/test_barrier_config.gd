extends GutTest

# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1): Die Werte der Barriere. Regel 8:
# alle .tres der Klasse laden und prüfen, dazu die Startwerte des PRDs.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/combat/barrier_config.tres"


func test_all_barrier_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BarrierConfig)

	assert_gt(all_configs.size(), 0)
	for config in all_configs:
		assert_eq((config as BarrierConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_start_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as BarrierConfig

	assert_eq(config.recharge_delay_ms, 4000.0)
	assert_eq(config.recharge_per_s_percent, 25.0)


func test_the_player_combat_config_uses_the_barrier_config() -> void:
	var combat := load("res://src/config/player_combat_config.tres") as PlayerCombatConfig

	assert_not_null(combat.barrier)
	assert_eq(combat.barrier.resource_path, CONFIG_PATH)


func test_a_negative_or_endless_delay_is_rejected() -> void:
	for invalid_delay: float in [-1.0, NAN, INF]:
		var config := BarrierConfig.new()
		config.recharge_delay_ms = invalid_delay

		assert_string_contains(
			" ".join(config.validate()), "recharge_delay_ms", "%s" % invalid_delay
		)


func test_a_recharge_of_zero_or_less_is_rejected() -> void:
	for invalid_rate: float in [0.0, -5.0, NAN]:
		var config := BarrierConfig.new()
		config.recharge_per_s_percent = invalid_rate

		assert_string_contains(
			" ".join(config.validate()), "recharge_per_s_percent", "%s" % invalid_rate
		)

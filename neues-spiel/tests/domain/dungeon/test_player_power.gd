extends GutTest

# Neu (PRD_Dungeon_Skalierung 11.1 und Akzeptanzkriterium 20): `PlayerPower.compute` ergibt für den
# Standard-Charakter ohne Ausrüstung genau `normalized_value`, bessere Werte erhöhen die Power, und
# DPS und EHP folgen den Formeln des PRD (von Hand nachgerechnet).

var _content: GameContent
var _config: PowerConfig
var _reference: FinalStats


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_config = PowerConfig.new()
	_reference = CharacterStats.compute_final_stats([], {}, _content)


func _compute(final_stats: FinalStats) -> PlayerPowerResult:
	return PlayerPower.compute(
		final_stats,
		_reference,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config
	)


## Die Endwerte des Standard-Charakters, ein Wert geändert.
func _with(stat_key: Stats.StatKey, new_total: float) -> FinalStats:
	var changed := CharacterStats.compute_final_stats([], {}, _content)
	changed.get_breakdown(stat_key).total = new_total
	return changed


func test_the_default_character_has_exactly_the_normalized_value() -> void:
	assert_eq(_compute(_reference).power, _config.normalized_value)
	_config.normalized_value = 250.0
	assert_eq(_compute(_reference).power, 250.0)


func test_without_normalization_the_power_is_the_geometric_mean_of_dps_and_ehp() -> void:
	_config.normalize_to_default_character = false
	_config.display_rounding = 0.001

	var result := _compute(_reference)

	assert_almost_eq(result.power, sqrt(result.dps * result.ehp), 0.01)


func test_dps_follows_damage_crit_projectiles_and_cooldown() -> void:
	var fireball := _content.dungeon.abilities.fireball
	var stats := AbilityCharacterStats.from_final_stats(_reference, _content.character_config)
	var effective := AbilityStats.compute(fireball, stats, [] as Array[AbilityUpgradeEffect])
	var crit_factor := 1.0 + stats.crit_chance * (stats.crit_damage - 1.0)
	var shots := effective.projectiles.size() / (effective.cooldown_ms / 1000.0)
	var expected_dps := effective.damage_per_hit * crit_factor * shots

	assert_almost_eq(_compute(_reference).dps, expected_dps, 0.0001)


func test_ehp_is_life_plus_regeneration_with_lifesteal() -> void:
	var stats := CharacterStats.compute_final_stats([], {}, _content)
	stats.max_hp.total = 200.0
	stats.hp_regen.total = 2.0
	stats.lifesteal.total = 0.1
	_config.regen_window_sec = 30.0
	_config.lifesteal_weight = 3.0

	# (200 + 2 mal 30) mal (1 + 0,1 mal 3) = 260 mal 1,3
	assert_almost_eq(_compute(stats).ehp, 338.0, 0.0001)


func test_more_life_damage_crit_or_speed_raise_the_power() -> void:
	var base_power := _compute(_reference).power

	assert_gt(
		_compute(_with(Stats.StatKey.MAX_HP, _reference.max_hp.total * 2.0)).power, base_power
	)
	assert_gt(
		_compute(_with(Stats.StatKey.ATTACK_DAMAGE, _reference.attack_damage.total * 2.0)).power,
		base_power
	)
	assert_gt(_compute(_with(Stats.StatKey.CRIT_CHANCE, 1.0)).power, base_power)
	assert_gt(_compute(_with(Stats.StatKey.COOLDOWN_REDUCTION, 0.5)).power, base_power)
	assert_gt(_compute(_with(Stats.StatKey.LIFESTEAL, 0.2)).power, base_power)
	assert_gt(_compute(_with(Stats.StatKey.HP_REGEN, 5.0)).power, base_power)


func test_double_damage_raises_the_power_by_the_dps_weight() -> void:
	_config.display_rounding = 0.0001
	var doubled := _compute(
		_with(Stats.StatKey.ATTACK_DAMAGE, _reference.attack_damage.total * 2.0)
	)

	assert_almost_eq(doubled.power, _config.normalized_value * pow(2.0, _config.dps_weight), 0.01)


func test_the_power_is_rounded_to_the_display_rounding() -> void:
	_config.display_rounding = 5.0

	var power := _compute(_with(Stats.StatKey.MAX_HP, _reference.max_hp.total * 1.3)).power

	assert_eq(fmod(power, 5.0), 0.0)


func test_the_config_checks_its_values() -> void:
	assert_eq(_config.validate(), [] as Array[String])
	_config.dps_weight = 0.0
	_config.regen_window_sec = -1.0
	_config.normalized_value = 0.0
	var problems := " ".join(_config.validate())

	for expected_part: String in ["dps_weight", "regen_window_sec", "normalized_value"]:
		assert_string_contains(problems, expected_part)


func test_the_real_power_configs_are_valid_files() -> void:
	for config_script: Script in [PowerConfig, RecommendedPowerConfig]:
		var configs := ResourceScan.load_all_of_class(
			"res://src/config/dungeon/power", config_script
		)

		assert_gt(configs.size(), 0)
		for config in configs:
			assert_eq(config.validate(), [] as Array[String], config.resource_path)

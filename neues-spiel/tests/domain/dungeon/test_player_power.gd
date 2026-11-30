extends GutTest

# Neu (PRD_Dungeon_Skalierung 11.1 und Akzeptanzkriterium 20): `PlayerPower.compute` ergibt für den
# Standard-Charakter ohne Ausrüstung genau `normalized_value`, bessere Werte erhöhen die Power, und
# DPS und EHP folgen den Formeln des PRD (von Hand nachgerechnet). PRD Balancing-Leiter 5.1: Die
# gewählten Talente laufen durch die Rechnung der Werte, ihre Schätzfaktoren kommen dazu. Härtung
# (18.11.2026): Die Features der Schlüsselknoten des Passivbaums zählen genauso.

var _content: GameContent
var _config: PowerConfig
var _reference: FinalStats


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_config = PowerConfig.new()
	_reference = CharacterStats.compute_final_stats([], {}, _content)


func _compute(
	final_stats: FinalStats, talent_nodes: Array[MasteryNodeDef] = []
) -> PlayerPowerResult:
	return PlayerPower.compute(
		final_stats,
		_reference,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config,
		talent_nodes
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


func test_a_talent_with_more_damage_raises_the_dps_through_the_ability_stats() -> void:
	var plus_ten_percent := MasteryFixture.build_node(&"a", 10.0)

	var with_talent := _compute(_reference, [plus_ten_percent] as Array[MasteryNodeDef])

	assert_almost_eq(with_talent.dps, _compute(_reference).dps * 1.1, 0.0001)
	assert_eq(with_talent.ehp, _compute(_reference).ehp)


func test_the_estimate_factors_of_the_talents_multiply_dps_and_ehp() -> void:
	var burn := MasteryFixture.build_node(&"a", 0.0)
	burn.power_dps_factor = 1.5
	var knockback := MasteryFixture.build_node(&"b", 0.0)
	knockback.power_dps_factor = 2.0
	knockback.power_ehp_factor = 1.2

	var with_talents := _compute(_reference, [burn, knockback] as Array[MasteryNodeDef])

	assert_almost_eq(with_talents.dps, _compute(_reference).dps * 3.0, 0.0001)
	assert_almost_eq(with_talents.ehp, _compute(_reference).ehp * 1.2, 0.0001)


func test_the_normalization_is_always_without_talents() -> void:
	_config.display_rounding = 0.0001
	var doubling := MasteryFixture.build_node(&"a", 0.0)
	doubling.power_dps_factor = 2.0

	var power := _compute(_reference, [doubling] as Array[MasteryNodeDef]).power

	assert_almost_eq(power, _config.normalized_value * pow(2.0, _config.dps_weight), 0.01)


func test_no_option_of_the_real_talent_tree_weakens_the_power() -> void:
	var tree := _content.mastery.get_tree(&"fireball")
	for rank in tree.ranks:
		for node in rank.options:
			var nodes: Array[MasteryNodeDef] = [node]
			assert_true(
				_compute(_reference, nodes).power >= _compute(_reference).power,
				"%s macht nicht schwächer" % node.id
			)


func test_a_keystone_counts_like_a_talent_with_its_effects_and_factors() -> void:
	# Der Schlüsselknoten der Test-Gruppe "fire" gibt einen Feuerball mehr (DPS mal 2); dazu ein
	# geschätzter Faktor 1,5 auf DPS und 1,2 auf EHP.
	var config := PassiveTreeFixture.build_config()
	config.keystones[0].bonus.power_dps_factor = 1.5
	config.keystones[0].bonus.power_ehp_factor = 1.2
	var keystone := PassiveTree.build(config).find_node("keystone:doppelfeuer")

	var with_keystone := PlayerPower.compute(
		_reference,
		_reference,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config,
		[] as Array[MasteryNodeDef],
		[keystone] as Array[PassiveNode]
	)

	assert_almost_eq(with_keystone.dps, _compute(_reference).dps * 3.0, 0.0001)
	assert_almost_eq(with_keystone.ehp, _compute(_reference).ehp * 1.2, 0.0001)


func test_small_and_notable_nodes_add_nothing_beyond_the_final_stats() -> void:
	var tree := PassiveTreeFixture.build_tree()
	var nodes: Array[PassiveNode] = [tree.find_node("fire:small:0"), tree.find_node("fire:notable")]

	var with_nodes := PlayerPower.compute(
		_reference,
		_reference,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config,
		[] as Array[MasteryNodeDef],
		nodes
	)

	assert_eq(with_nodes.power, _compute(_reference).power)

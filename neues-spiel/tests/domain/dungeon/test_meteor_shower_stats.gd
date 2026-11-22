extends GutTest

# Portiert aus computeMeteorShowerStats.test.ts (TheIdle, features/dungeon/model/), 11 Tests.
# Config aus der echten `.tres`, Basiswert 100 (`AbilityStatsFixture`), der erwartete Schaden wird
# aus dem Faktor der Config nachgerechnet. Zusätze am Ende.

const CONFIG_PATH: String = "res://src/config/dungeon/meteor_shower_config.tres"

var _config: MeteorShowerConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as MeteorShowerConfig


func _compute(
	stats: AbilityCharacterStats, effects: Array[AbilityUpgradeEffect] = []
) -> MeteorShowerStats:
	return MeteorShowerStats.compute(_config, stats, effects)


func _baseline() -> AbilityCharacterStats:
	return AbilityStatsFixture.build_baseline_stats()


func _build_percent_effect(effect: AbilityUpgradeEffect, percent: float) -> AbilityUpgradeEffect:
	effect.set("percent", percent)
	return effect


func _build_extra_strikes(count: int) -> MeteorShowerExtraStrikesEffect:
	var effect := MeteorShowerExtraStrikesEffect.new()
	effect.count = count
	return effect


func _base_damage() -> float:
	return _config.base_damage_factor * AbilityStatsFixture.BASELINE_ATTACK_DAMAGE


func test_uses_base_damage_unchanged_when_attack_damage_equals_the_character_baseline() -> void:
	assert_almost_eq(_compute(_baseline()).damage_per_strike, _base_damage(), 0.000001)


func test_scales_damage_proportionally_to_attack_damage_relative_to_the_baseline() -> void:
	var result := _compute(AbilityStatsFixture.build_stats_with_attack(300.0))

	assert_almost_eq(result.damage_per_strike, _base_damage() * 3.0, 0.000001)


func test_applies_character_cooldown_reduction_to_the_spawn_interval() -> void:
	var result := _compute(AbilityStatsFixture.build_stats_with_reduction(0.4))

	assert_almost_eq(result.spawn_interval_ms, _config.spawn_interval_ms * 0.6, 0.000001)


func test_carries_crit_stats_straight_through() -> void:
	var result := _compute(AbilityStatsFixture.build_stats(100.0, 0.25, 3.0, 0.0, 0.0))

	assert_eq(result.crit_chance, 0.25)
	assert_eq(result.crit_damage, 3.0)


func test_uses_the_base_radius_and_the_configured_base_strikes_per_spawn_by_default() -> void:
	var result := _compute(_baseline(), [])

	assert_eq(result.radius_px, _config.radius_px)
	assert_eq(result.strikes_per_spawn, _config.strikes_per_spawn)


func test_increases_the_radius_by_the_configured_percent_for_one_radius_boost_pick() -> void:
	var boost := _build_percent_effect(MeteorShowerRadiusBoostEffect.new(), 20.0)

	assert_almost_eq(_compute(_baseline(), [boost]).radius_px, _config.radius_px * 1.2, 0.000001)


func test_stacks_radius_boosts_additively_not_multiplicatively() -> void:
	var boost := _build_percent_effect(MeteorShowerRadiusBoostEffect.new(), 20.0)

	var result := _compute(_baseline(), [boost, boost])

	assert_almost_eq(result.radius_px, _config.radius_px * 1.4, 0.000001)  # nicht 1,2 mal 1,2


func test_increases_damage_by_the_configured_percent_for_one_damage_boost_pick() -> void:
	var boost := _build_percent_effect(MeteorShowerDamageBoostEffect.new(), 20.0)

	var result := _compute(_baseline(), [boost])

	assert_almost_eq(result.damage_per_strike, _base_damage() * 1.2, 0.000001)


func test_stacks_damage_boosts_additively_not_multiplicatively() -> void:
	var boost := _build_percent_effect(MeteorShowerDamageBoostEffect.new(), 20.0)

	var result := _compute(_baseline(), [boost, boost])

	assert_almost_eq(result.damage_per_strike, _base_damage() * 1.4, 0.000001)


func test_adds_2_extra_strikes_on_top_of_the_base_strikes_per_spawn_for_one_swarm_pick() -> void:
	var result := _compute(_baseline(), [_build_extra_strikes(2)])

	assert_eq(result.strikes_per_spawn, _config.strikes_per_spawn + 2)


func test_stacks_extra_strikes_additively_across_multiple_picks() -> void:
	var result := _compute(_baseline(), [_build_extra_strikes(2), _build_extra_strikes(2)])

	assert_eq(result.strikes_per_spawn, _config.strikes_per_spawn + 4)


# --- Zusätze (nicht in der Referenz) ---


func test_boosts_and_extra_strikes_work_together_without_touching_each_other() -> void:
	var effects: Array[AbilityUpgradeEffect] = [
		_build_percent_effect(MeteorShowerRadiusBoostEffect.new(), 20.0),
		_build_percent_effect(MeteorShowerDamageBoostEffect.new(), 50.0),
		_build_extra_strikes(2),
	]

	var result := _compute(_baseline(), effects)

	assert_almost_eq(result.radius_px, _config.radius_px * 1.2, 0.000001)
	assert_almost_eq(result.damage_per_strike, _base_damage() * 1.5, 0.000001)
	assert_eq(result.strikes_per_spawn, _config.strikes_per_spawn + 2)
	assert_almost_eq(result.spawn_interval_ms, _config.spawn_interval_ms, 0.000001)


func test_the_spawn_interval_never_falls_below_zero() -> void:
	assert_eq(_compute(AbilityStatsFixture.build_stats_with_reduction(1.5)).spawn_interval_ms, 0.0)


func test_the_real_config_gives_the_values_of_the_reference_at_baseline() -> void:
	# METEOR_SHOWER_CONFIG: Schaden = Basiswert mal 1,5, Intervall 2500 ms, Radius 120, 2 Schläge.
	var result := _compute(_baseline())

	assert_almost_eq(result.damage_per_strike, 150.0, 0.000001)
	assert_almost_eq(result.spawn_interval_ms, 2500.0, 0.000001)
	assert_eq(result.radius_px, 120.0)
	assert_eq(result.strikes_per_spawn, 2)


func test_the_cooldown_reduction_upgrade_shortens_the_spawn_interval() -> void:
	var reduction := CooldownReductionEffect.new()
	reduction.percent = 5.0
	var effects: Array[AbilityUpgradeEffect] = [reduction]

	var result := _compute(_baseline(), effects)

	assert_almost_eq(result.spawn_interval_ms, _config.spawn_interval_ms * 0.95, 0.000001)


# Wandlung Weltenbrecher (PRD Fähigkeiten-Wandlung 4.1)


func test_the_worldbreaker_merges_all_meteors_into_one_bigger_slower_meteor() -> void:
	var worldbreaker := MeteorWorldbreakerEffect.new()
	var extra := _build_extra_strikes(6)

	var result := _compute(_baseline(), [extra, worldbreaker])

	var strikes := _config.strikes_per_spawn + 6
	assert_eq(result.strikes_per_spawn, 1)
	assert_almost_eq(result.damage_per_strike, _base_damage() * strikes, 0.000001)
	assert_almost_eq(result.radius_px, _config.radius_px * 2.0, 0.000001)
	assert_almost_eq(result.spawn_interval_ms, _config.spawn_interval_ms * 1.3, 0.000001)
	assert_almost_eq(result.warning_duration_ms, _config.warning_duration_ms * 1.5, 0.000001)
	assert_eq(result.knockback_px, 140.0)
	assert_true(result.targets_densest_group)


func test_without_the_worldbreaker_there_is_no_knockback_and_the_normal_warning() -> void:
	var result := _compute(_baseline())

	assert_eq(result.knockback_px, 0.0)
	assert_eq(result.warning_duration_ms, _config.warning_duration_ms)
	assert_false(result.targets_densest_group)


# Wandlungen Sternenregen und Glutkrater (PRD Fähigkeiten-Wandlung 4.1)


func test_the_starfall_lowers_the_damage_lengthens_the_interval_and_dims_the_warnings() -> void:
	var starfall := MeteorStarfallEffect.new()

	var result := _compute(_baseline(), [starfall])

	assert_almost_eq(result.damage_per_strike, _base_damage() * 0.4, 0.000001)
	assert_almost_eq(result.spawn_interval_ms, _config.spawn_interval_ms * 2.4, 0.000001)
	assert_eq(result.warning_alpha_scale, 0.5)
	assert_eq(result.starfall, starfall)


func test_the_ember_crater_lowers_the_impact_but_keeps_the_full_damage_for_the_lava() -> void:
	var crater := MeteorEmberCraterEffect.new()
	crater.lava = FirePuddleParams.new()

	var result := _compute(_baseline(), [crater])

	assert_almost_eq(result.damage_per_strike, _base_damage() * 0.7, 0.000001)
	assert_almost_eq(result.lava_hit_damage, _base_damage(), 0.000001)
	assert_eq(result.ember_crater, crater)

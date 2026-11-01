extends GutTest

# Portiert aus computeFlameCloakStats.test.ts (TheIdle, features/dungeon/model/), 7 Tests. Config
# aus der echten `.tres`, Basiswert 100 (`AbilityStatsFixture`), der erwartete Schaden wird aus dem
# Faktor der Config nachgerechnet (siehe `test_firewave_stats.gd`). Zusätze am Ende.

const CONFIG_PATH: String = "res://src/config/dungeon/flame_cloak_config.tres"

var _config: FlameCloakConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as FlameCloakConfig


func _compute(
	stats: AbilityCharacterStats, effects: Array[AbilityUpgradeEffect] = []
) -> FlameCloakStats:
	return FlameCloakStats.compute(_config, stats, effects)


func _build_radius_boost(percent: float) -> FlameCloakRadiusBoostEffect:
	var effect := FlameCloakRadiusBoostEffect.new()
	effect.percent = percent
	return effect


func _base_damage_per_tick() -> float:
	return _config.base_damage_per_tick_factor * AbilityStatsFixture.BASELINE_ATTACK_DAMAGE


func test_uses_base_damage_per_tick_unchanged_when_attack_damage_equals_the_baseline() -> void:
	var result := _compute(AbilityStatsFixture.build_baseline_stats())

	assert_almost_eq(result.damage_per_tick, _base_damage_per_tick(), 0.000001)


func test_scales_damage_proportionally_to_attack_damage_relative_to_the_baseline() -> void:
	var result := _compute(AbilityStatsFixture.build_stats_with_attack(300.0))

	assert_almost_eq(result.damage_per_tick, _base_damage_per_tick() * 3.0, 0.000001)


func test_applies_character_cooldown_reduction_to_the_tick_interval() -> void:
	var result := _compute(AbilityStatsFixture.build_stats_with_reduction(0.4))

	assert_almost_eq(result.tick_interval_ms, _config.base_tick_interval_ms * 0.6, 0.000001)


func test_carries_the_configured_radius_and_crit_stats_straight_through() -> void:
	var result := _compute(AbilityStatsFixture.build_stats(100.0, 0.25, 3.0, 0.0, 0.0))

	assert_eq(result.radius_px, _config.radius_px)
	assert_eq(result.crit_chance, 0.25)
	assert_eq(result.crit_damage, 3.0)


func test_uses_the_base_radius_unchanged_with_no_radius_boost_picks() -> void:
	var result := _compute(AbilityStatsFixture.build_baseline_stats(), [])

	assert_eq(result.radius_px, _config.radius_px)


func test_increases_the_radius_by_the_configured_percent_for_one_radius_boost_pick() -> void:
	var result := _compute(AbilityStatsFixture.build_baseline_stats(), [_build_radius_boost(15.0)])

	assert_almost_eq(result.radius_px, _config.radius_px * 1.15, 0.000001)


func test_stacks_radius_boosts_additively_not_multiplicatively() -> void:
	var boost := _build_radius_boost(15.0)

	var result := _compute(AbilityStatsFixture.build_baseline_stats(), [boost, boost])

	assert_almost_eq(result.radius_px, _config.radius_px * 1.3, 0.000001)  # nicht 1,15 mal 1,15


# --- Zusätze (nicht in der Referenz) ---


func test_effects_of_other_abilities_change_nothing() -> void:
	var piercing := AbilityStatsFixture.build_piercing()
	var damage_boost := AbilityStatsFixture.build_damage_upgrade()

	var result := _compute(AbilityStatsFixture.build_baseline_stats(), [piercing, damage_boost])

	assert_eq(result.radius_px, _config.radius_px)
	assert_almost_eq(result.damage_per_tick, _base_damage_per_tick(), 0.000001)


func test_the_tick_interval_never_falls_below_zero() -> void:
	var result := _compute(AbilityStatsFixture.build_stats_with_reduction(1.5))

	assert_eq(result.tick_interval_ms, 0.0)


func test_the_real_config_gives_the_values_of_the_reference_at_baseline() -> void:
	# FLAME_CLOAK_CONFIG: Schaden je Tick = Basiswert mal 0,35, Tick 500 ms, Radius 200.
	var result := _compute(AbilityStatsFixture.build_baseline_stats())

	assert_almost_eq(result.damage_per_tick, 35.0, 0.000001)
	assert_almost_eq(result.tick_interval_ms, 500.0, 0.000001)
	assert_eq(result.radius_px, 200.0)


func test_the_cooldown_reduction_upgrade_shortens_the_tick_interval() -> void:
	var reduction := CooldownReductionEffect.new()
	reduction.percent = 5.0
	var effects: Array[AbilityUpgradeEffect] = [reduction]

	var result := _compute(AbilityStatsFixture.build_baseline_stats(), effects)

	assert_almost_eq(result.tick_interval_ms, _config.base_tick_interval_ms * 0.95, 0.000001)

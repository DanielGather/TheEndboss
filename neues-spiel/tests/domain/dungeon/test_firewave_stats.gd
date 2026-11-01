extends GutTest

# Portiert aus computeFirewaveStats.test.ts (TheIdle, features/dungeon/model/), 5 Tests. Die
# Referenz importiert `FIREWAVE_CONFIG` und `STAT_RANGES.attackDamage.default`; hier kommt die
# Config aus der echten `.tres` und der Basiswert aus `AbilityStatsFixture` (100). Der Grundschaden
# der Config ist ein Vielfaches des Basiswerts (`base_damage_factor`), der erwartete Schaden wird
# daraus nachgerechnet. Zusätze am Ende.

const CONFIG_PATH: String = "res://src/config/dungeon/firewave_config.tres"

var _config: FirewaveConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as FirewaveConfig


func _base_damage() -> float:
	return _config.base_damage_factor * AbilityStatsFixture.BASELINE_ATTACK_DAMAGE


func test_uses_base_damage_unchanged_when_attack_damage_equals_the_character_baseline() -> void:
	var result := FirewaveStats.compute(_config, AbilityStatsFixture.build_baseline_stats())

	assert_almost_eq(result.damage_per_pulse, _base_damage(), 0.000001)


func test_scales_damage_proportionally_to_attack_damage_relative_to_the_baseline() -> void:
	var stats := AbilityStatsFixture.build_stats_with_attack(300.0)

	var result := FirewaveStats.compute(_config, stats)

	assert_almost_eq(result.damage_per_pulse, _base_damage() * 3.0, 0.000001)


func test_uses_base_cooldown_unchanged_with_no_character_cdr() -> void:
	var result := FirewaveStats.compute(_config, AbilityStatsFixture.build_baseline_stats())

	assert_almost_eq(result.cooldown_ms, _config.base_cooldown_ms, 0.000001)


func test_applies_character_cooldown_reduction_via_the_shared_cooldown_formula() -> void:
	var stats := AbilityStatsFixture.build_stats_with_reduction(0.4)

	var result := FirewaveStats.compute(_config, stats)

	assert_almost_eq(result.cooldown_ms, _config.base_cooldown_ms * 0.6, 0.000001)


func test_carries_the_configured_radius_and_crit_stats_straight_through() -> void:
	var stats := AbilityStatsFixture.build_stats(100.0, 0.25, 3.0, 0.0, 0.0)

	var result := FirewaveStats.compute(_config, stats)

	assert_eq(result.radius_px, _config.radius_px)
	assert_eq(result.crit_chance, 0.25)
	assert_eq(result.crit_damage, 3.0)


# --- Zusätze (nicht in der Referenz) ---


func test_the_cooldown_never_falls_below_zero() -> void:
	var stats := AbilityStatsFixture.build_stats_with_reduction(1.5)

	assert_eq(FirewaveStats.compute(_config, stats).cooldown_ms, 0.0)


func test_the_real_config_gives_the_values_of_the_reference_at_baseline() -> void:
	# FIREWAVE_CONFIG: baseDamage = Basiswert (Faktor 1), Abklingzeit 4000 ms, Radius 220.
	var result := FirewaveStats.compute(_config, AbilityStatsFixture.build_baseline_stats())

	assert_almost_eq(result.damage_per_pulse, 100.0, 0.000001)
	assert_almost_eq(result.cooldown_ms, 4000.0, 0.000001)
	assert_eq(result.radius_px, 220.0)


func test_the_damage_follows_the_factor_of_the_config() -> void:
	# Die echte Config hat den Faktor 1; mit einem anderen muss der Schaden mitgehen.
	var double_config := FirewaveConfig.new()
	double_config.base_damage_factor = 2.0

	var result := FirewaveStats.compute(double_config, AbilityStatsFixture.build_baseline_stats())

	assert_almost_eq(result.damage_per_pulse, 200.0, 0.000001)


func _cooldown_reduction(percent: float) -> CooldownReductionEffect:
	var effect := CooldownReductionEffect.new()
	effect.percent = percent
	return effect


func test_the_cooldown_reduction_upgrade_shortens_the_cooldown() -> void:
	# "Schnellere Zauber" gilt für alle Fähigkeiten: 5 % weniger Abklingzeit.
	var effects: Array[AbilityUpgradeEffect] = [_cooldown_reduction(5.0)]

	var result := FirewaveStats.compute(
		_config, AbilityStatsFixture.build_baseline_stats(), effects
	)

	assert_almost_eq(result.cooldown_ms, _config.base_cooldown_ms * 0.95, 0.000001)


func test_cooldown_reduction_upgrades_multiply_with_each_other_and_the_character_reduction(
) -> void:
	var effects: Array[AbilityUpgradeEffect] = [_cooldown_reduction(5.0), _cooldown_reduction(5.0)]

	var result := FirewaveStats.compute(
		_config, AbilityStatsFixture.build_stats_with_reduction(0.4), effects
	)

	assert_almost_eq(result.cooldown_ms, _config.base_cooldown_ms * 0.6 * 0.95 * 0.95, 0.000001)

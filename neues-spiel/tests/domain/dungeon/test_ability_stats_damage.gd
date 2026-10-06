extends GutTest

# Portiert aus computeEffectiveAbilityStats.test.ts (TheIdle, features/dungeon/model/), Teil 1 von 3
# (15 der 33 Tests): Schaden, Abklingzeit und durchgereichte Werte. Teil 2 steht in
# `test_ability_stats_projectiles.gd` (Projektile, Durchschlag, Explosion, 13 Tests), Teil 3 in
# `test_ability_stats_selection.gd` (`selectApplicableUpgradeEffects`, 5 Tests).
#
# Der Basiswert des Angriffsschadens ist hier 100 statt `STAT_RANGES.attackDamage.default`
# (`AbilityStatsFixture`), der Feuerball hat den Grundschaden 10 wie `FIREBALL` der Referenz. Die
# erwarteten Zahlen sind die der Referenz. Zusätze am Ende: Dinge, die die Referenz nicht prüft.


func _compute(
	stats: AbilityCharacterStats, effects: Array[AbilityUpgradeEffect]
) -> EffectiveAbilityStats:
	return AbilityStats.compute(AbilityStatsFixture.build_fireball(), stats, effects)


func _baseline() -> AbilityCharacterStats:
	return AbilityStatsFixture.build_baseline_stats()


func test_uses_base_damage_unchanged_when_attack_damage_equals_the_character_baseline() -> void:
	var result := _compute(_baseline(), [])

	assert_almost_eq(result.damage_per_hit, 10.0, 0.000001)


func test_scales_damage_proportionally_to_attack_damage_relative_to_the_baseline() -> void:
	var stats := AbilityStatsFixture.build_stats_with_attack(300.0)

	assert_almost_eq(_compute(stats, []).damage_per_hit, 30.0, 0.000001)


func test_uses_base_cooldown_unchanged_with_no_character_cdr_and_no_upgrades() -> void:
	assert_almost_eq(_compute(_baseline(), []).cooldown_ms, 500.0, 0.000001)


func test_applies_character_cooldown_reduction_via_the_shared_cooldown_formula() -> void:
	var stats := AbilityStatsFixture.build_stats_with_reduction(0.4)

	assert_almost_eq(_compute(stats, []).cooldown_ms, 300.0, 0.000001)


func test_reduces_cooldown_by_50_percent_for_one_cooldown_reduction_upgrade() -> void:
	var cooldown_upgrade := AbilityStatsFixture.build_cooldown_upgrade()

	assert_almost_eq(_compute(_baseline(), [cooldown_upgrade]).cooldown_ms, 250.0, 0.000001)


func test_stacks_cooldown_reduction_multiplicatively_not_additively() -> void:
	var cooldown_upgrade := AbilityStatsFixture.build_cooldown_upgrade()

	var result := _compute(_baseline(), [cooldown_upgrade, cooldown_upgrade])

	assert_almost_eq(result.cooldown_ms, 125.0, 0.000001)  # 500 * 0.5 * 0.5


func test_combines_character_cooldown_reduction_and_upgrade_cooldown_reduction_multiplicatively(
) -> void:
	var stats := AbilityStatsFixture.build_stats_with_reduction(0.4)

	var result := _compute(stats, [AbilityStatsFixture.build_cooldown_upgrade()])

	assert_almost_eq(result.cooldown_ms, 150.0, 0.000001)  # 500 * 0.6 * 0.5


func test_increases_damage_by_the_configured_percent_for_one_damage_bonus_upgrade() -> void:
	var result := _compute(_baseline(), [AbilityStatsFixture.build_damage_upgrade()])

	assert_almost_eq(result.damage_per_hit, 10.5, 0.000001)  # 10 * 1.05


func test_stacks_damage_bonus_additively_not_multiplicatively() -> void:
	var damage_upgrade := AbilityStatsFixture.build_damage_upgrade()

	var result := _compute(_baseline(), [damage_upgrade, damage_upgrade])

	assert_almost_eq(result.damage_per_hit, 11.0, 0.000001)  # 10 * 1.10, nicht 1.05 * 1.05


func test_applies_damage_bonus_on_top_of_the_characters_attack_damage_scaling() -> void:
	var stats := AbilityStatsFixture.build_stats_with_attack(300.0)

	var result := _compute(stats, [AbilityStatsFixture.build_damage_upgrade()])

	assert_almost_eq(result.damage_per_hit, 31.5, 0.000001)  # (10 * 3) * 1.05


func test_adds_flat_damage_bonus_straight_to_base_damage_at_baseline_character_stats() -> void:
	var result := _compute(_baseline(), [AbilityStatsFixture.build_flat_damage_upgrade()])

	assert_almost_eq(result.damage_per_hit, 10.5, 0.000001)


func test_stacks_flat_damage_bonus_additively_across_multiple_selections() -> void:
	var flat_upgrade := AbilityStatsFixture.build_flat_damage_upgrade()

	var result := _compute(_baseline(), [flat_upgrade, flat_upgrade])

	assert_almost_eq(result.damage_per_hit, 11.0, 0.000001)  # Grundschaden 10 + 1


func test_scales_the_flat_bonus_with_attack_damage_too_since_it_raises_base_damage_first() -> void:
	var stats := AbilityStatsFixture.build_stats_with_attack(300.0)

	var result := _compute(stats, [AbilityStatsFixture.build_flat_damage_upgrade()])

	assert_almost_eq(result.damage_per_hit, 31.5, 0.000001)  # (10 + 0.5) * 3


func test_applies_a_percent_damage_bonus_on_top_of_an_already_raised_base_variant_a() -> void:
	var result := _compute(
		_baseline(),
		[
			AbilityStatsFixture.build_flat_damage_upgrade(),
			AbilityStatsFixture.build_damage_upgrade()
		]
	)

	# (10 + 0.5) * 1.05, NICHT 10 * 1.05 + 0.5
	assert_almost_eq(result.damage_per_hit, 11.025, 0.000001)


func test_carries_crit_and_lifesteal_straight_through_from_character_stats() -> void:
	var stats := AbilityStatsFixture.build_stats(100.0, 0.25, 3.0, 0.0, 0.1)

	var result := _compute(stats, [])

	assert_eq(result.crit_chance, 0.25)
	assert_eq(result.crit_damage, 3.0)
	assert_eq(result.lifesteal, 0.1)


# --- Zusätze (nicht in der Referenz) ---


func test_carries_range_and_projectile_speed_of_the_ability_through() -> void:
	var result := _compute(_baseline(), [])

	assert_eq(result.range_px, 500.0)
	assert_eq(result.projectile_speed_px, 700.0)


func test_the_cooldown_never_falls_below_zero() -> void:
	# Eine Verringerung über 100 % käme aus den Endwerten nie (Deckel 40 %), die Berechnung deckelt
	# trotzdem (`Math.max(0, cooldownMs)`).
	var stats := AbilityStatsFixture.build_stats_with_reduction(1.5)

	assert_eq(_compute(stats, []).cooldown_ms, 0.0)


func test_the_baseline_of_attack_damage_decides_how_much_one_point_is_worth() -> void:
	# Basiswert 50 statt 100: Bei Angriffsschaden 100 ist der Faktor 2, also 20 statt 10.
	var stats := AbilityCharacterStats.create(100.0, 0.0, 2.0, 0.0, 0.0, 50.0)
	var fireball := AbilityStatsFixture.build_fireball()

	var result := AbilityStats.compute(fireball, stats, [])

	# Grundschaden = 0,1 * 50 = 5, mal 100 / 50.
	assert_almost_eq(result.damage_per_hit, 10.0, 0.000001)


func test_the_input_effects_stay_unchanged() -> void:
	var effects: Array[AbilityUpgradeEffect] = [AbilityStatsFixture.build_double_shot()]

	_compute(_baseline(), effects)

	assert_eq(effects.size(), 1)

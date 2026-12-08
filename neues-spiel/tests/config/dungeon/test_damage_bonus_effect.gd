extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5.4, Etappe 3): `DamageBonusEffect` trägt auch Abzüge (bis −90 %)
# und einen Tag-Filter. Erwartet mit dem Feuerball der Tests (Grundschaden 10): −30 % ergibt 7.


func _effect(percent: float, affected_tags: int = 0) -> DamageBonusEffect:
	var effect := DamageBonusEffect.new()
	effect.percent = percent
	effect.affected_tags = affected_tags
	return effect


func test_a_bonus_and_a_penalty_are_valid() -> void:
	for percent: float in [5.0, 100.0, 105.0, 200.0, -1.0, -30.0, -90.0]:
		assert_eq(_effect(percent).validate(), [] as Array[String], str(percent))


func test_zero_and_values_outside_the_range_are_refused() -> void:
	for percent: float in [0.0, -90.5, 200.5, NAN, INF]:
		assert_eq(_effect(percent).validate().size(), 1, str(percent))


func test_a_penalty_lowers_the_damage() -> void:
	var effects: Array[AbilityUpgradeEffect] = [_effect(-30.0)]

	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(), AbilityStatsFixture.build_baseline_stats(), effects
	)

	assert_almost_eq(stats.damage_per_hit, 7.0, 0.000001)


func test_bonus_and_penalty_add_up() -> void:
	var effects: Array[AbilityUpgradeEffect] = [_effect(-30.0), _effect(50.0)]

	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(), AbilityStatsFixture.build_baseline_stats(), effects
	)

	assert_almost_eq(stats.damage_per_hit, 12.0, 0.000001)


func test_the_damage_never_falls_below_the_limit() -> void:
	# −60 % und −60 % wären −120 %; die Grenze der Upgrades hält 10 % des Schadens.
	var effects: Array[AbilityUpgradeEffect] = [_effect(-60.0), _effect(-60.0)]
	var limits := UpgradeLimits.new()
	limits.min_damage_factor = 0.1

	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		effects,
		limits
	)

	assert_almost_eq(stats.damage_per_hit, 1.0, 0.000001)


func test_without_a_tag_filter_it_applies_to_every_ability() -> void:
	var effect := _effect(10.0)

	assert_true(effect.applies_to_tags(AbilityTag.Tag.PROJECTILE))
	assert_true(effect.applies_to_tags(AbilityTag.Tag.AURA))
	assert_true(effect.applies_to_tags(0))


func test_with_a_tag_filter_it_applies_to_abilities_with_one_of_the_tags() -> void:
	var effect := _effect(10.0, AbilityTag.Tag.AREA | AbilityTag.Tag.AURA)

	assert_true(effect.applies_to_tags(AbilityTag.Tag.AURA | AbilityTag.Tag.FIRE))
	assert_true(effect.applies_to_tags(AbilityTag.Tag.AREA))
	assert_false(effect.applies_to_tags(AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE))


func test_a_penalty_reads_as_less_damage() -> void:
	var texts := UpgradeStrengthTexts.new()

	assert_eq(_effect(15.0).describe_strength(texts), "+15 % erhöhter Schaden")
	assert_eq(_effect(-30.0).describe_strength(texts), "−30 % Schaden")

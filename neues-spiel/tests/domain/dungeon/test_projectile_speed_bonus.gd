extends GutTest

# Neu (PRD Feuerball-Talentbaum 5, Talent "Windfeuer"): mehr Geschosstempo in Prozent. Stapel
# addieren sich wie der Schaden-Prozentzuschlag.


func _speed_bonus(percent: float) -> ProjectileSpeedBonusEffect:
	var effect := ProjectileSpeedBonusEffect.new()
	effect.percent = percent
	return effect


func _compute(effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(), AbilityStatsFixture.build_baseline_stats(), effects
	)


func test_without_the_bonus_the_fireball_flies_at_its_base_speed() -> void:
	var base_speed := AbilityStatsFixture.build_fireball().projectile_speed_px

	assert_eq(_compute([]).projectile_speed_px, base_speed)


func test_the_bonus_raises_the_speed_by_its_percent() -> void:
	var base_speed := AbilityStatsFixture.build_fireball().projectile_speed_px

	assert_almost_eq(_compute([_speed_bonus(15.0)]).projectile_speed_px, base_speed * 1.15, 0.0001)


func test_stacks_add_up() -> void:
	var base_speed := AbilityStatsFixture.build_fireball().projectile_speed_px

	assert_almost_eq(
		_compute([_speed_bonus(15.0), _speed_bonus(10.0)]).projectile_speed_px,
		base_speed * 1.25,
		0.0001
	)


func test_the_strength_text_names_the_percent() -> void:
	var texts := UpgradeStrengthTexts.new()

	assert_eq(_speed_bonus(15.0).describe_strength(texts), "+15 % Geschosstempo")


func test_the_percent_must_be_above_zero_and_at_most_one_hundred() -> void:
	assert_eq(_speed_bonus(15.0).validate(), [] as Array[String])
	assert_false(_speed_bonus(0.0).validate().is_empty())
	assert_false(_speed_bonus(101.0).validate().is_empty())

extends GutTest

# Neu (PRD Feuerball-Talentbaum 4.2, 11): Die Effekte der gewählten Talente wirken nach denselben
# Regeln wie die Upgrades des Laufs und stehen vor ihnen (Basis → Talente → Lauf-Upgrades).
# Basiswert 100 und Grundschaden 10 (`AbilityStatsFixture`).


func _compute(
	run_effects: Array[AbilityUpgradeEffect], mastery_effects: Array[AbilityUpgradeEffect]
) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		run_effects,
		null,
		mastery_effects
	)


func _damage_bonus(percent: float) -> DamageBonusEffect:
	var effect := DamageBonusEffect.new()
	effect.percent = percent
	return effect


func _explosion(radius_px: float) -> ExplosionOnImpactEffect:
	var effect := ExplosionOnImpactEffect.new()
	effect.radius_px = radius_px
	effect.damage_multiplier = 0.5
	return effect


func test_without_talents_the_stats_are_those_of_the_run() -> void:
	var run_effects: Array[AbilityUpgradeEffect] = [_damage_bonus(5.0)]

	assert_eq(
		_compute(run_effects, []).damage_per_hit,
		(
			AbilityStats
			. compute(
				AbilityStatsFixture.build_fireball(),
				AbilityStatsFixture.build_baseline_stats(),
				run_effects
			)
			. damage_per_hit
		)
	)


func test_a_talent_adds_up_with_the_run_upgrades_by_the_same_rule() -> void:
	# 10 Grundschaden mal (1 + (10 + 5) / 100).
	var result := _compute([_damage_bonus(5.0)], [_damage_bonus(10.0)])

	assert_almost_eq(result.damage_per_hit, 11.5, 0.0001)


func test_talents_come_before_the_run_upgrades() -> void:
	# Bei der Explosion gilt der erste Stapel: der des Talents.
	var result := _compute([_explosion(80.0)], [_explosion(40.0)])

	assert_eq(result.explosion_radius_px, 40.0)

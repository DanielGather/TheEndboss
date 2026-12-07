extends GutTest

# Neu (PRD Schadensrechnung wie in PoE, Daniel 07.12.): Im Boss-Kampf liegen die Prozente auf den
# Angriffsschaden aus Ausrüstung, Rahmen und Passivbaum im selben Topf wie die Zuschläge der Runen.
# Stab 1,5 mit +12 % aus der Ausrüstung (Endwert 1,68) und Schwere Glut +45 %: 1,5 × (1 + 0,57)
# = 2,355 (vorher 1,68 × 1,45 = 2,436).


func _final_stats() -> FinalStats:
	var final_stats := FinalStats.new()
	final_stats.attack_damage = StatBreakdown.create(1.5, 0.12, 0.0, 1.68)
	return final_stats


func _boost(percent: float) -> BossFireballBoost:
	var damage := DamageBonusEffect.new()
	damage.percent = percent
	return BossFireballBoost.from_effects([damage] as Array[AbilityUpgradeEffect])


func test_the_spell_knows_the_percents_of_the_equipment() -> void:
	var stats := SpellCombatStats.from_final_stats(_final_stats())

	assert_almost_eq(stats.damage, 1.68, 0.000001)
	assert_almost_eq(stats.attack_increased_percent, 12.0, 0.000001)


func test_the_boosted_hit_counts_every_percent_in_one_pot() -> void:
	var stats := SpellCombatStats.from_final_stats(_final_stats())

	var boosted := _boost(45.0).apply_to_stats(stats)

	assert_almost_eq(boosted.damage, 1.5 * 1.57, 0.000001)


func test_without_runes_the_hit_is_the_attack_damage() -> void:
	var stats := SpellCombatStats.from_final_stats(_final_stats())

	assert_almost_eq(_boost(0.0).apply_to_stats(stats).damage, 1.68, 0.000001)


func test_the_copies_keep_the_percents_of_the_equipment() -> void:
	var stats := SpellCombatStats.from_final_stats(_final_stats())

	assert_almost_eq(stats.with_area_scale(2.0).attack_increased_percent, 12.0, 0.000001)
	assert_almost_eq(stats.with_damage_factor(2.0).attack_increased_percent, 12.0, 0.000001)


func test_the_breakdown_matches_the_boss_hit() -> void:
	var final_stats := _final_stats()
	var character := AbilityCharacterStats.from_final_stats(
		final_stats, load("res://src/config/character_config.tres") as CharacterConfig
	)
	var fireball := AbilityStatsFixture.build_fireball()
	var heavy := SkillDamageSource.create("Schwere Glut", 45.0, 0.0, 1.0, false)
	var breakdown := SkillDamageBreakdown.build(
		"Feuerball", fireball, character, [heavy] as Array[SkillDamageSource]
	)

	var boosted := _boost(45.0).apply_to_stats(SpellCombatStats.from_final_stats(final_stats))

	assert_almost_eq(
		breakdown.get_boss_hit(), boosted.damage * fireball.base_damage_factor, 0.000001
	)

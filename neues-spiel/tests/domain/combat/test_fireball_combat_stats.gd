extends GutTest

# Neu, ohne TS-Vorlage: `FireballCombatStats` (gleichnamiger Typ in fireball.behavior.ts) aus den
# Endwerten (`readPlayerCombatSnapshot` in BossGame.ts). Regel 9: Schaden aus
# `attack_damage`, Krit aus `crit_chance` und `crit_damage`, Abklingzeit aus `cooldown_reduction`.
# Jeder Wert steht im Test mit einer eigenen Zahl, damit eine Verwechslung (Krit-Chance statt
# Lebensraub) sofort auffällt.


func _final_stats_with_distinct_values() -> FinalStats:
	var final_stats := FinalStats.new()
	final_stats.max_hp = StatBreakdown.create(0.0, 0.0, 0.0, 111.0)
	final_stats.hp_regen = StatBreakdown.create(0.0, 0.0, 0.0, 2.5)
	final_stats.attack_damage = StatBreakdown.create(0.0, 0.0, 0.0, 7.25)
	final_stats.move_speed = StatBreakdown.create(0.0, 0.0, 0.0, 333.0)
	final_stats.crit_chance = StatBreakdown.create(0.0, 0.0, 0.0, 0.31)
	final_stats.crit_damage = StatBreakdown.create(0.0, 0.0, 0.0, 2.75)
	final_stats.lifesteal = StatBreakdown.create(0.0, 0.0, 0.0, 0.07)
	final_stats.cooldown_reduction = StatBreakdown.create(0.0, 0.0, 0.0, 0.22)
	return final_stats


func test_the_damage_is_the_attack_damage_total() -> void:
	var stats := FireballCombatStats.from_final_stats(_final_stats_with_distinct_values())

	assert_eq(stats.damage, 7.25)


func test_the_crit_values_are_crit_chance_and_crit_damage() -> void:
	var stats := FireballCombatStats.from_final_stats(_final_stats_with_distinct_values())

	assert_eq(stats.crit_chance, 0.31)
	assert_eq(stats.crit_damage, 2.75)


func test_the_cooldown_reduction_is_the_cooldown_reduction_total() -> void:
	var stats := FireballCombatStats.from_final_stats(_final_stats_with_distinct_values())

	assert_eq(stats.cooldown_reduction, 0.22)


func test_it_reads_the_total_not_the_base_or_the_bonus() -> void:
	var final_stats := FinalStats.new()
	final_stats.attack_damage = StatBreakdown.create(1.0, 0.1, 0.0, 1.1)

	var stats := FireballCombatStats.from_final_stats(final_stats)

	assert_eq(stats.damage, 1.1)


func test_create_keeps_the_four_values() -> void:
	var stats := FireballCombatStats.create(1.0, 0.2, 3.0, 0.4)

	assert_eq(stats.damage, 1.0)
	assert_eq(stats.crit_chance, 0.2)
	assert_eq(stats.crit_damage, 3.0)
	assert_eq(stats.cooldown_reduction, 0.4)

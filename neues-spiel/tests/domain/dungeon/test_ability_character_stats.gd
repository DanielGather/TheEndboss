extends GutTest

# Neu, ohne TS-Vorlage: `AbilityCharacterStats` (computeEffectiveAbilityStats.ts in TheIdle) aus den
# Endwerten. Regel 9: Schaden aus `attack_damage`, Krit aus `crit_chance` und `crit_damage`,
# Abklingzeit aus `cooldown_reduction`, Lebensraub aus `lifesteal`. Jeder Wert hat im Test eine
# eigene Zahl, damit eine Verwechslung auffällt. Der Basiswert des Angriffsschadens
# (`STAT_RANGES.attackDamage.default` der Referenz) kommt aus der `CharacterConfig`.

const CHARACTER_CONFIG_PATH: String = "res://src/config/character_config.tres"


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


func test_create_keeps_every_value() -> void:
	var stats := AbilityCharacterStats.create(7.0, 0.1, 2.5, 0.2, 0.05, 4.0)

	assert_eq(stats.attack_damage, 7.0)
	assert_eq(stats.crit_chance, 0.1)
	assert_eq(stats.crit_damage, 2.5)
	assert_eq(stats.cooldown_reduction, 0.2)
	assert_eq(stats.lifesteal, 0.05)
	assert_eq(stats.attack_damage_baseline, 4.0)


func test_the_damage_scale_is_the_attack_damage_relative_to_the_baseline() -> void:
	assert_eq(
		AbilityCharacterStats.create(300.0, 0.0, 2.0, 0.0, 0.0, 100.0).get_damage_scale(), 3.0
	)
	assert_eq(AbilityCharacterStats.create(50.0, 0.0, 2.0, 0.0, 0.0, 100.0).get_damage_scale(), 0.5)
	assert_eq(AbilityCharacterStats.create(0.0, 0.0, 2.0, 0.0, 0.0, 100.0).get_damage_scale(), 0.0)


func test_from_final_stats_reads_the_totals_of_the_endwerte() -> void:
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig

	var stats := AbilityCharacterStats.from_final_stats(
		_final_stats_with_distinct_values(), character_config
	)

	assert_eq(stats.attack_damage, 7.25)
	assert_eq(stats.crit_chance, 0.31)
	assert_eq(stats.crit_damage, 2.75)
	assert_eq(stats.cooldown_reduction, 0.22)
	assert_eq(stats.lifesteal, 0.07)


func test_from_final_stats_takes_the_baseline_from_the_character_config() -> void:
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig

	var stats := AbilityCharacterStats.from_final_stats(
		_final_stats_with_distinct_values(), character_config
	)

	assert_eq(stats.attack_damage_baseline, character_config.attack_damage.default_value)
	assert_gt(stats.attack_damage_baseline, 0.0)


func test_from_final_stats_keeps_life_regeneration_and_speed_for_the_display() -> void:
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig

	var stats := AbilityCharacterStats.from_final_stats(
		_final_stats_with_distinct_values(), character_config
	)

	assert_eq(stats.max_hp, 111.0)
	assert_eq(stats.hp_regen, 2.5)
	assert_eq(stats.move_speed, 333.0)


func test_run_bonuses_raise_regeneration_and_speed() -> void:
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig
	var stats := AbilityCharacterStats.from_final_stats(
		_final_stats_with_distinct_values(), character_config
	)
	var tally := AbilityEffectTally.new()
	tally.add_regen_bonus(0.5)
	tally.add_move_speed_bonus(10.0)

	var boosted := stats.with_run_bonuses(tally)

	assert_almost_eq(boosted.hp_regen, 3.0, 0.0001)
	assert_almost_eq(boosted.move_speed, 366.3, 0.0001)
	assert_eq(boosted.max_hp, 111.0)


## PRD Schadensrechnung wie in PoE (Daniel 07.12.): Grundwert (Stab) und Prozente von Ausrüstung
## und Passivbaum kommen getrennt an; 1,5 × 1,12 = 1,68 → Grundwert 1,5, +12 %.
func test_the_percents_of_the_equipment_come_apart_from_the_base() -> void:
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig
	var final_stats := _final_stats_with_distinct_values()
	final_stats.attack_damage = StatBreakdown.create(1.5, 0.12, 0.0, 1.68)

	var stats := AbilityCharacterStats.from_final_stats(final_stats, character_config)

	assert_almost_eq(stats.attack_damage, 1.5, 0.0001)
	assert_almost_eq(stats.attack_increased_percent, 12.0, 0.0001)
	assert_almost_eq(stats.get_total_attack_damage(), 1.68, 0.0001)
	var boosted := stats.with_run_bonuses(AbilityEffectTally.new())
	assert_almost_eq(boosted.attack_increased_percent, 12.0, 0.0001)

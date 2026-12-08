extends GutTest

# Neu (PRD Schadensrechnung wie in PoE, Daniel 07.12.): Die Prozente auf den Angriffsschaden aus
# Ausrüstung, Rahmen und Passivbaum (`AbilityCharacterStats.attack_increased_percent`) liegen im
# Dungeon im selben Topf wie die Zuschläge der Runen, Karten und Talente. Sie rechnen vom Grundwert
# (Stab) und nehmen flachen Grundschaden mit. Basiswert 100 wie in `AbilityStatsFixture`, der
# Feuerball hat den Grundschaden 10.

const FIREWAVE_PATH: String = "res://src/config/dungeon/firewave_config.tres"
const FLAME_CLOAK_PATH: String = "res://src/config/dungeon/flame_cloak_config.tres"
const METEOR_PATH: String = "res://src/config/dungeon/meteor_shower_config.tres"


func _with_equipment_percent(percent: float) -> AbilityCharacterStats:
	var stats := AbilityStatsFixture.build_baseline_stats()
	stats.attack_increased_percent = percent
	return stats


## 10 × (1 + 12 % + 5 %) = 11,7 (nicht 10 × 1,12 × 1,05 = 11,76).
func test_the_percents_of_the_equipment_share_one_pot_with_the_upgrades() -> void:
	var result := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		_with_equipment_percent(12.0),
		[AbilityStatsFixture.build_damage_upgrade()]
	)

	assert_almost_eq(result.damage_per_hit, 11.7, 0.000001)


## (10 + 0,5) × 1,12.
func test_flat_damage_takes_the_percents_of_the_equipment_along() -> void:
	var flat_upgrade := AbilityStatsFixture.build_flat_damage_upgrade()

	var result := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(), _with_equipment_percent(12.0), [flat_upgrade]
	)

	assert_almost_eq(result.damage_per_hit, (10.0 + flat_upgrade.amount) * 1.12, 0.000001)


func test_the_firewave_counts_the_percents_of_the_equipment() -> void:
	var config := load(FIREWAVE_PATH) as FirewaveConfig
	var plain := FirewaveStats.compute(config, AbilityStatsFixture.build_baseline_stats())

	var raised := FirewaveStats.compute(config, _with_equipment_percent(12.0))

	assert_almost_eq(raised.damage_per_pulse, plain.damage_per_pulse * 1.12, 0.000001)


func test_the_flame_cloak_counts_the_percents_of_the_equipment() -> void:
	var config := load(FLAME_CLOAK_PATH) as FlameCloakConfig
	var plain := FlameCloakStats.compute(config, AbilityStatsFixture.build_baseline_stats(), [])

	var raised := FlameCloakStats.compute(config, _with_equipment_percent(12.0), [])

	assert_almost_eq(raised.damage_per_tick, plain.damage_per_tick * 1.12, 0.000001)


func test_the_meteor_shower_counts_the_percents_of_the_equipment() -> void:
	var config := load(METEOR_PATH) as MeteorShowerConfig
	var plain := MeteorShowerStats.compute(config, AbilityStatsFixture.build_baseline_stats(), [])

	var raised := MeteorShowerStats.compute(config, _with_equipment_percent(12.0), [])

	assert_almost_eq(raised.damage_per_strike, plain.damage_per_strike * 1.12, 0.000001)


## Die Aufschlüsselung „Schaden pro Treffer“ zählt die Prozente der Ausrüstung in die Summe der
## Zuschläge und trifft wie der Kampf.
func test_the_breakdown_counts_the_percents_of_the_equipment_like_the_fight() -> void:
	var fireball := AbilityStatsFixture.build_fireball()
	var stats := _with_equipment_percent(12.0)

	var breakdown := SkillDamageBreakdown.build(
		"Feuerball", fireball, stats, [] as Array[SkillDamageSource]
	)

	assert_almost_eq(breakdown.get_damage_percent(true), 12.0, 0.000001)
	assert_almost_eq(breakdown.get_damage_percent(false), 12.0, 0.000001)
	var fight := AbilityStats.compute(fireball, stats, [])
	assert_almost_eq(breakdown.get_dungeon_hit(), fight.damage_per_hit, 0.000001)


## Daniel 08.12.: Der Prozent-Faktor (Berufung, Schlüsselknoten) kommt aus den Endwerten mit, damit
## die Anzeige den Stab ohne ihn nennen kann; Kopien für den Lauf behalten ihn.
func test_the_more_factor_comes_from_the_final_stats_and_stays_in_run_copies() -> void:
	var final_stats := FinalStats.new()
	final_stats.attack_damage = StatBreakdown.create(1.0, 0.5, 0.06, 1.0 * 1.5 * 1.06, 0.0, 0.0)
	var config := SaveFixture.load_content().character_config

	var stats := AbilityCharacterStats.from_final_stats(final_stats, config)

	assert_almost_eq(stats.attack_more_percent, 6.0, 0.000001)
	assert_almost_eq(stats.attack_damage, 1.06, 0.000001, "der Grundwert trifft wie bisher")
	var copy := stats.with_run_bonuses(AbilityEffectTally.from_effects([]))
	assert_almost_eq(copy.attack_more_percent, 6.0, 0.000001)

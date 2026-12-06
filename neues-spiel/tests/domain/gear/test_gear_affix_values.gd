extends GutTest
## `GearAffixValues`: der Wert eines gewürfelten Platzes. Erwartung von Hand aus dem PRD Item-Affixe
## 4.4: Bereich des Tiers an der Stelle des Wurfs, gerundet auf den Schritt, als Grundwert mal 1,5.
## Leben: Einheit 3, T6 = 6–15, T1 = 36–45, Schritt 1. Krit-Chance: Einheit 0,4 %, T4 = 2,4–3,6 %,
## Schritt 0,1 %. Frostschaden: T5 = 4–7 %, Schritt 0,1.

const CONFIG_PATH: String = "res://src/config/gear/gear_affix_config.tres"

var config: GearAffixConfig


func before_all() -> void:
	config = load(CONFIG_PATH) as GearAffixConfig


func _value(affix_id: StringName, tier: int, roll_t: float, is_base_value: bool = false) -> float:
	return GearAffixValues.get_value(
		RolledAffix.create(affix_id, tier, roll_t), is_base_value, config
	)


func test_the_worst_and_the_best_roll_give_the_ends_of_the_tier() -> void:
	assert_almost_eq(_value(&"life", 6, 0.0), 6.0, 0.0001)
	assert_almost_eq(_value(&"life", 6, 1.0), 15.0, 0.0001)
	assert_almost_eq(_value(&"life", 1, 0.0), 36.0, 0.0001)
	assert_almost_eq(_value(&"life", 1, 1.0), 45.0, 0.0001)


func test_a_roll_in_between_is_rounded_to_the_step_of_the_affix() -> void:
	# 6 + 9 × 0,3 = 8,7 → 9 (Schritt 1).
	assert_almost_eq(_value(&"life", 6, 0.3), 9.0, 0.0001)
	# 2,4 % + 1,2 % × 0,6 = 3,12 % → 3,1 % (Schritt 0,1 %).
	assert_almost_eq(_value(&"crit_chance", 4, 0.6), 0.031, 0.00001)
	# 4 + 3 × 0,5 = 5,5 % (Schritt 0,1, in Prozent).
	assert_almost_eq(_value(&"frost_damage", 5, 0.5), 5.5, 0.0001)


func test_a_base_value_is_one_and_a_half_times_as_large() -> void:
	# 6 + 9 × 0,3 = 8,7; × 1,5 = 13,05 → 13.
	assert_almost_eq(_value(&"life", 6, 0.3, true), 13.0, 0.0001)
	# T1 bester Wurf: 45 × 1,5 = 67,5 → 68.
	assert_almost_eq(_value(&"life", 1, 1.0, true), 68.0, 0.0001)
	# Krit-Chance T2: 4,0–5,2 %; Wurf 0,5 = 4,6 %; × 1,5 = 6,9 %.
	assert_almost_eq(_value(&"crit_chance", 2, 0.5, true), 0.069, 0.00001)


func test_a_count_affix_is_its_count_whatever_was_rolled() -> void:
	assert_eq(_value(&"extra_projectile", RolledAffix.NO_TIER, 0.0), 1.0)
	assert_eq(_value(&"extra_pierce", RolledAffix.NO_TIER, 0.0, true), 1.0, "nie mal 1,5")


func test_an_unknown_affix_is_worth_nothing() -> void:
	assert_eq(_value(&"ghost", 3, 0.5), 0.0)


func test_the_stat_block_of_a_piece_holds_only_its_character_stats() -> void:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(&"barrier", 6, 1.0),
		RolledAffix.create(&"frost_damage", 5, 0.5),
	]
	var piece := ItemAffixes.create(RolledAffix.create(&"life", 6, 0.3), affixes, 0, "crypt")

	var stats := GearAffixValues.to_stat_block(piece, config)

	assert_almost_eq(stats.get_value(Stats.StatKey.MAX_HP), 13.0, 0.0001, "Grundwert mal 1,5")
	assert_almost_eq(stats.get_value(Stats.StatKey.BARRIER), 10.0, 0.0001, "T6 bester Wurf")
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		if stat_key not in [Stats.StatKey.MAX_HP, Stats.StatKey.BARRIER]:
			assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))

extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.4, Etappe 3): Die Regeln des Blutmagiers am Leben der Figur.
# Überfluss: Heilung über das volle Leben füllt die Barriere bis 30 % des maximalen Lebens, auch
# ohne eigene Barriere; Regeneration heilt dafür auch bei vollem Leben weiter; das Aufladen füllt
# nur bis zur eigenen Barriere. Gerinnung lädt 20 % schneller. Zähne zeigen: Lebensraub unter 50 %
# Leben um ein Fünftel stärker. Werte: `BarrierConfig` mit Startwerten (4000 ms Wartezeit, 25 % je
# Sekunde).

const TOLERANCE: float = 0.0001


func _vitals(rules: Array[PassiveRuleDef], own_barrier: float = 0.0) -> PlayerVitals:
	var vitals := PlayerVitals.create(100.0, BarrierConfig.new(), CharacterRules.create(rules))
	vitals.set_maximums(100.0, own_barrier)
	return vitals


func test_overheal_fills_the_barrier_up_to_thirty_percent_of_life() -> void:
	var vitals := _vitals([OverhealBarrierRule.new()] as Array[PassiveRuleDef])
	vitals.take_damage(10.0)

	var healed := vitals.heal(25.0, PlayerVitals.SOURCE_REGEN)

	assert_eq([vitals.hp, vitals.barrier, vitals.max_barrier], [100.0, 15.0, 30.0])
	assert_eq(healed, 25.0, "Leben und Barriere zählen als Heilung")
	vitals.heal(100.0, PlayerVitals.SOURCE_LIFESTEAL)
	assert_eq(vitals.barrier, 30.0, "nicht über 30 % des Lebens")


func test_without_overflow_healing_stops_at_full_life() -> void:
	var vitals := _vitals([] as Array[PassiveRuleDef])

	assert_eq(vitals.heal(50.0, PlayerVitals.SOURCE_REGEN), 0.0)
	assert_eq(vitals.barrier, 0.0)


func test_regeneration_at_full_life_fills_the_barrier() -> void:
	var vitals := _vitals([OverhealBarrierRule.new()] as Array[PassiveRuleDef])

	vitals.regenerate(10.0, 1000.0, true)

	assert_almost_eq(vitals.barrier, 10.0, TOLERANCE)


func test_recharging_fills_only_the_own_barrier() -> void:
	var vitals := _vitals([OverhealBarrierRule.new()] as Array[PassiveRuleDef], 10.0)
	assert_eq([vitals.barrier, vitals.max_barrier], [10.0, 30.0])
	vitals.heal(100.0, PlayerVitals.SOURCE_REGEN)
	assert_eq(vitals.barrier, 30.0)

	vitals.take_damage(25.0)
	vitals.tick(4000.0)
	vitals.tick(1000.0)
	assert_almost_eq(vitals.barrier, 7.5, TOLERANCE, "25 % von 10 je Sekunde")
	vitals.tick(10000.0)
	assert_almost_eq(vitals.barrier, 10.0, TOLERANCE, "nur bis zur eigenen Barriere")


func test_clotting_recharges_twenty_percent_faster() -> void:
	var vitals := _vitals([BarrierRechargeRule.new()] as Array[PassiveRuleDef], 100.0)
	vitals.take_damage(100.0)

	vitals.tick(4000.0)
	vitals.tick(1000.0)

	assert_almost_eq(vitals.barrier, 30.0, TOLERANCE, "25 je Sekunde mal 1,2")


func test_bared_teeth_strengthen_lifesteal_below_half_life() -> void:
	var rule := LowLifeRule.new()
	rule.lifesteal_bonus_percent = 20.0
	var low := _vitals([rule] as Array[PassiveRuleDef])
	var high := _vitals([rule] as Array[PassiveRuleDef])
	low.take_damage(60.0)
	high.take_damage(40.0)

	low.apply_lifesteal(100.0, 0.1)
	high.apply_lifesteal(100.0, 0.1)

	assert_almost_eq(low.hp, 52.0, TOLERANCE, "40 + 10 × 1,2")
	assert_almost_eq(high.hp, 70.0, TOLERANCE, "60 + 10")

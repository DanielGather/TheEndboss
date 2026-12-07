extends GutTest

# PRD Boss-Ressourcen und Unikate 5.4 (Etappe 6): Selbstbrand des Glutträgers. Die Figur verliert
# je Sekunde 1,5 % ihres maximalen Lebens (aus `unique_ember_bearer.tres`). Kein Treffer: an der
# Barriere vorbei, ohne Treffer-Zähler, ohne die Wartezeit der Barriere neu zu setzen, auch
# während der Unverwundbarkeit. Nie tödlich (hält bei 1 Leben). Mit Geisterhaut zahlt die Barriere
# (aus dem Leben ohne Geisterhaut gerechnet), bis sie leer ist (F4). Nicht im Damage-Meter.

const BEARER_PATH: String = "res://src/config/items/unique_ember_bearer.tres"
const BARRIER_PATH: String = "res://src/config/combat/barrier_config.tres"
const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001

var _burn: SelfBurnRule


func before_all() -> void:
	var bearer := load(BEARER_PATH) as GridEquipmentItemDef
	_burn = bearer.unique.rules[0] as SelfBurnRule


func _vitals(
	max_hp: float, own_barrier: float = 0.0, barrier_config: BarrierConfig = null
) -> PlayerVitals:
	var rules: Array[PassiveRuleDef] = [_burn]
	var vitals := PlayerVitals.create(max_hp, barrier_config, CharacterRules.create(rules))
	vitals.set_maximums(max_hp, own_barrier)
	return vitals


func _ghost_skin() -> LifeToBarrierRule:
	var tree := load(TREE_PATH) as PassiveTreeConfig
	for keystone in tree.keystones:
		if keystone.id == &"geisterhaut":
			return keystone.bonus.rules[0] as LifeToBarrierRule
	return null


func test_the_ember_bearer_burns_one_and_a_half_percent_per_second() -> void:
	assert_not_null(_burn, "Der Glutträger trägt den Selbstbrand als Regel")
	assert_almost_eq(_burn.life_share_per_s, 0.015, TOLERANCE)
	assert_eq(_burn.validate(), [] as Array[String])


func test_the_life_falls_by_the_share_of_the_maximum_each_second() -> void:
	var vitals := _vitals(200.0)

	vitals.tick(1000.0)
	assert_almost_eq(vitals.hp, 197.0, TOLERANCE, "200 × 1,5 % = 3 je Sekunde")
	vitals.tick(500.0)
	assert_almost_eq(vitals.hp, 195.5, TOLERANCE, "eine halbe Sekunde: 1,5")


func test_without_the_rule_nothing_burns() -> void:
	var vitals := PlayerVitals.create(200.0)

	vitals.tick(1000.0)

	assert_eq(vitals.hp, 200.0)


func test_the_burn_is_no_hit() -> void:
	var vitals := _vitals(200.0, 50.0, load(BARRIER_PATH) as BarrierConfig)

	vitals.tick(1000.0)

	assert_eq(vitals.barrier, 50.0, "an der Barriere vorbei")
	assert_eq(vitals.damage_taken_count, 0, "zählt nicht als erlittener Schaden")
	assert_almost_eq(vitals.hp, 197.0, TOLERANCE)


func test_the_barrier_keeps_recharging_while_burning() -> void:
	var config := load(BARRIER_PATH) as BarrierConfig
	var vitals := _vitals(200.0, 100.0, config)
	vitals.take_damage(40.0)

	vitals.tick(config.recharge_delay_ms)
	assert_eq(vitals.barrier, 60.0, "die Wartezeit läuft ab, der Brand setzt sie nicht neu")
	vitals.tick(1000.0)
	assert_almost_eq(vitals.barrier, 85.0, TOLERANCE, "25 % von 100 je Sekunde")


func test_the_burn_works_during_invulnerability() -> void:
	var vitals := _vitals(200.0)
	vitals.grant_invulnerability(5000.0)

	vitals.tick(1000.0)

	assert_almost_eq(vitals.hp, 197.0, TOLERANCE)


func test_the_burn_never_kills() -> void:
	var vitals := _vitals(200.0)
	vitals.take_damage(198.0)

	vitals.tick(10000.0)
	assert_eq(vitals.hp, 1.0, "hält bei 1 Leben")
	vitals.tick(10000.0)
	assert_eq(vitals.hp, 1.0)
	assert_true(vitals.is_alive())


func test_a_dead_figure_does_not_burn() -> void:
	var vitals := _vitals(200.0)
	vitals.take_lethal_damage()

	vitals.tick(1000.0)

	assert_eq(vitals.hp, 0.0)


func test_regeneration_works_against_the_burn() -> void:
	var vitals := _vitals(200.0)

	vitals.tick(1000.0)
	vitals.regenerate(2.0, 1000.0, true)

	assert_almost_eq(vitals.hp, 199.0, TOLERANCE, "−3 + 2")


func test_lifesteal_works_against_the_burn() -> void:
	var vitals := _vitals(200.0)

	vitals.tick(1000.0)
	vitals.apply_lifesteal(100.0, 0.05)

	assert_almost_eq(vitals.hp, 200.0, TOLERANCE, "−3 + 5, höchstens voll")


func test_with_ghost_skin_the_barrier_pays_from_the_unconverted_life() -> void:
	var ghost_skin := _ghost_skin()
	var rules: Array[PassiveRuleDef] = [_burn, ghost_skin]
	var vitals := PlayerVitals.create(200.0, null, CharacterRules.create(rules))
	vitals.set_maximums(200.0, 0.0)
	var start_barrier := 200.0 * ghost_skin.barrier_share_percent / 100.0
	assert_almost_eq(vitals.barrier, start_barrier, TOLERANCE)

	vitals.tick(1000.0)
	assert_almost_eq(vitals.barrier, start_barrier - 3.0, TOLERANCE, "1,5 % von 200, nicht von 1")
	assert_eq(vitals.hp, vitals.max_hp, "das kleine Leben bleibt")
	assert_eq(vitals.damage_taken_count, 0)

	vitals.tick(1000000.0)
	assert_eq(vitals.barrier, 0.0, "hört bei leerer Barriere auf")
	assert_eq(vitals.hp, vitals.max_hp, "und geht nicht aufs Leben")


func test_the_burn_is_not_in_the_damage_meter() -> void:
	var meter := DamageMeterTally.create(10000.0, 5000.0, 240)
	var vitals := _vitals(200.0, 50.0, load(BARRIER_PATH) as BarrierConfig)
	vitals.damage_meter = meter

	vitals.tick(1000.0)

	assert_eq(meter.get_absorbs(), [] as Array[DamageMeterAmount])
	assert_eq(meter.get_heals(), [] as Array[DamageMeterAmount])
	assert_eq(meter.get_total_effective(), 0.0)
	assert_eq(meter.get_rows(1000.0), [] as Array[DamageMeterRow])


func test_a_rule_needs_a_share_between_zero_and_one() -> void:
	var rule := SelfBurnRule.new()
	rule.life_share_per_s = 0.0
	assert_false(rule.validate().is_empty())
	rule.life_share_per_s = 1.0
	assert_false(rule.validate().is_empty())
	rule.life_share_per_s = 0.02
	assert_true(rule.validate().is_empty())


func test_the_shares_of_several_rules_add_up() -> void:
	var other := SelfBurnRule.new()
	other.life_share_per_s = 0.01
	var rules: Array[PassiveRuleDef] = [_burn, LowLifeRule.new(), other]

	assert_almost_eq(SelfBurnRule.total_share(rules), 0.025, TOLERANCE)
	assert_eq(SelfBurnRule.total_share([] as Array[PassiveRuleDef]), 0.0)

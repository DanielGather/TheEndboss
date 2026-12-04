extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): die Schlüsselknoten am Leben der Figur.
# Kaltes Blut verteilt erlittenen Schaden über 4 s (Takte zuerst an die Barriere, ohne die
# Wartezeit neu zu setzen), mindert Heilung um 30 % und lässt tödliche Boss-Mechaniken sofort
# wirken. Am Abgrund deckelt das Leben bei 35 % (Überheilung darüber füllt mit Überfluss die
# Barriere). Geisterhaut macht das maximale Leben 1 und 60 % des Lebens zu Barriere; Abzüge vom
# Leben (Glaskanone, Blutpakt) rechnen vorher, Aderlass zahlt mit der Barriere. Werte aus der
# echten `passive_tree.tres`.

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const BLOOD_PACT_PATH: String = "res://src/config/runes/traits/trait_life_price.tres"
const TOLERANCE: float = 0.0001

var _tree: PassiveTreeConfig


func before_all() -> void:
	_tree = load(TREE_PATH) as PassiveTreeConfig


func _rule_of(keystone_id: StringName) -> PassiveRuleDef:
	for keystone in _tree.keystones:
		if keystone.id == keystone_id:
			return keystone.bonus.rules[0]
	return null


func _vitals(
	keystone_ids: Array[StringName], max_hp: float = 100.0, own_barrier: float = 0.0
) -> PlayerVitals:
	var rules: Array[PassiveRuleDef] = []
	for keystone_id in keystone_ids:
		rules.append(_rule_of(keystone_id))
	var vitals := PlayerVitals.create(max_hp, BarrierConfig.new(), CharacterRules.create(rules))
	vitals.set_maximums(max_hp, own_barrier)
	return vitals


func test_cold_blood_spreads_a_hit_over_four_seconds() -> void:
	var rule := _rule_of(&"kaltes_blut") as DamageOverTimeIntakeRule
	var vitals := _vitals([&"kaltes_blut"])

	vitals.take_damage(40.0)
	assert_eq(vitals.hp, 100.0, "nicht sofort")
	vitals.tick(rule.spread_ms / 4.0)
	assert_almost_eq(vitals.hp, 90.0, TOLERANCE, "ein Viertel nach einem Viertel der Zeit")
	vitals.tick(rule.spread_ms)
	assert_almost_eq(vitals.hp, 60.0, TOLERANCE, "danach nichts mehr")


func test_cold_blood_ticks_hit_the_barrier_first_and_keep_its_wait() -> void:
	var config := BarrierConfig.new()
	var vitals := _vitals([&"kaltes_blut"], 100.0, 20.0)
	vitals.take_damage(40.0)
	var spread_ms := (_rule_of(&"kaltes_blut") as DamageOverTimeIntakeRule).spread_ms

	vitals.tick(spread_ms / 2.0)

	assert_almost_eq(vitals.barrier, 0.0, TOLERANCE, "20 Schaden gehen an die Barriere")
	assert_almost_eq(vitals.hp, 100.0, TOLERANCE)
	vitals.tick(config.recharge_delay_ms - spread_ms / 2.0 + 1000.0)
	assert_gt(vitals.barrier, 0.0, "nur der Treffer setzt die Wartezeit, nicht die Takte")


func test_cold_blood_heals_thirty_percent_less() -> void:
	var vitals := _vitals([&"kaltes_blut"])
	vitals.hp = 50.0

	assert_almost_eq(vitals.heal(10.0, PlayerVitals.SOURCE_REGEN), 7.0, TOLERANCE)
	assert_almost_eq(vitals.heal(10.0, PlayerVitals.SOURCE_REWARD), 10.0, TOLERANCE, "Belohnung")


func test_cold_blood_keeps_lethal_boss_mechanics_lethal() -> void:
	var vitals := _vitals([&"kaltes_blut"])

	vitals.take_lethal_damage()

	assert_false(vitals.is_alive())


func test_cold_blood_spread_damage_can_kill_and_a_revive_forgets_it() -> void:
	var vitals := _vitals([&"kaltes_blut"])
	vitals.take_damage(1000.0)
	assert_true(vitals.is_alive(), "der Treffer selbst tötet nicht")

	vitals.tick(1000.0)
	assert_false(vitals.is_alive(), "die Takte schon")
	vitals.revive(0.5)
	vitals.tick(10000.0)
	assert_almost_eq(vitals.hp, 50.0, TOLERANCE, "nach der Wiederbelebung kommt nichts mehr")


func test_at_the_abyss_life_starts_and_stays_at_thirty_five_percent() -> void:
	var vitals := _vitals([&"am_abgrund"])

	assert_almost_eq(vitals.hp, 35.0, TOLERANCE)
	assert_almost_eq(vitals.get_hp_fraction(), 0.35, TOLERANCE, "Schmerzrausch sieht 65 % fehlen")
	assert_eq(vitals.heal(50.0, PlayerVitals.SOURCE_REGEN), 0.0)
	vitals.take_damage(20.0)
	vitals.heal(50.0, PlayerVitals.SOURCE_LIFESTEAL)
	assert_almost_eq(vitals.hp, 35.0, TOLERANCE)
	vitals.take_lethal_damage()
	vitals.revive(1.0)
	assert_almost_eq(vitals.hp, 35.0, TOLERANCE, "auch nach der Wiederbelebung")


func test_at_the_abyss_overheal_starts_at_the_cap() -> void:
	var rules: Array[PassiveRuleDef] = [_rule_of(&"am_abgrund"), OverhealBarrierRule.new()]
	var vitals := PlayerVitals.create(100.0, BarrierConfig.new(), CharacterRules.create(rules))
	vitals.set_maximums(100.0, 0.0)

	vitals.heal(10.0, PlayerVitals.SOURCE_REGEN)

	assert_almost_eq(vitals.hp, 35.0, TOLERANCE)
	assert_almost_eq(vitals.barrier, 10.0, TOLERANCE)


func test_ghost_skin_turns_sixty_percent_of_life_into_barrier() -> void:
	var vitals := _vitals([&"geisterhaut"], 200.0, 10.0)

	assert_eq([vitals.max_hp, vitals.hp], [1.0, 1.0])
	assert_almost_eq(vitals.max_barrier, 10.0 + 120.0, TOLERANCE, "eigene Barriere plus 60 %")
	assert_almost_eq(vitals.barrier, 130.0, TOLERANCE, "voll zu Beginn")
	assert_eq(vitals.get_hp_fraction(), 1.0, "Schmerzrausch sieht volles Leben")


func test_ghost_skin_makes_regeneration_and_lifesteal_worthless_but_overflow_still_fills() -> void:
	var plain := _vitals([&"geisterhaut"], 200.0)
	plain.take_damage(50.0)
	plain.regenerate(100.0, 1000.0, true)
	plain.apply_lifesteal(1000.0, 1.0)
	assert_almost_eq(plain.barrier, 70.0, TOLERANCE, "nichts füllt die Barriere")

	var rules: Array[PassiveRuleDef] = [_rule_of(&"geisterhaut"), OverhealBarrierRule.new()]
	var overflow := PlayerVitals.create(200.0, BarrierConfig.new(), CharacterRules.create(rules))
	overflow.set_maximums(200.0, 0.0)
	overflow.take_damage(50.0)
	overflow.heal(30.0, PlayerVitals.SOURCE_REGEN)
	assert_almost_eq(overflow.barrier, 100.0, TOLERANCE, "Überfluss füllt die Barriere weiter")


func test_ghost_skin_converts_after_glass_cannon_and_blood_pact() -> void:
	var glass_cannon := _keystone_percent_max_hp(&"glaskanone")
	var blood_pact := _blood_pact_percent() / 100.0
	var base := 100.0
	# Blutpakt mit zwei wirkenden Runen: Die Abzüge stecken schon im maximalen Leben der Endwerte.
	var final_max_hp := base * (1.0 + glass_cannon - 2.0 * blood_pact)
	var vitals := _vitals([&"geisterhaut"], final_max_hp)

	assert_lt(final_max_hp, base)
	assert_almost_eq(vitals.max_barrier, final_max_hp * 0.6, TOLERANCE)
	assert_eq(vitals.max_hp, 1.0)


func test_ghost_skin_pays_bloodletting_with_the_barrier_or_the_cast_fails() -> void:
	var vitals := _vitals([&"geisterhaut"], 200.0)
	var share := 0.05

	assert_true(vitals.pay_cast_cost(share))
	assert_almost_eq(vitals.barrier, 120.0 - 10.0, TOLERANCE, "5 % des Lebens vor der Umwandlung")
	assert_eq(vitals.hp, 1.0)
	vitals.barrier = 5.0
	assert_false(vitals.pay_cast_cost(share), "zu wenig Barriere: der Wurf fällt aus")
	assert_almost_eq(vitals.barrier, 5.0, TOLERANCE, "nichts bezahlt")


func test_without_ghost_skin_bloodletting_still_pays_life() -> void:
	var vitals := _vitals([], 200.0, 50.0)

	assert_true(vitals.pay_cast_cost(0.05))

	assert_almost_eq(vitals.hp, 190.0, TOLERANCE)
	assert_almost_eq(vitals.barrier, 50.0, TOLERANCE)


func _keystone_percent_max_hp(keystone_id: StringName) -> float:
	for keystone in _tree.keystones:
		if keystone.id == keystone_id:
			return keystone.bonus.percent_stats.max_hp
	return 0.0


func _blood_pact_percent() -> float:
	return (load(BLOOD_PACT_PATH) as StaffTraitLifePrice).life_price_percent

extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): Die sieben neuen Schlüsselknoten hängen hinter
# den sieben neuen Clustern und tragen ihre Regel mit den Startwerten aus dem PRD. Am Abgrund und
# Reine Lehre zählen zum Schaden je Treffer; die Regeln zählen nicht zur gemessenen Stärke (Faktoren
# 1, keine Werte und Effekte).

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001
## Schlüsselknoten → Cluster aus PRD 5.2.
const ATTACHED: Dictionary[StringName, StringName] = {
	&"kaltes_blut": &"raureif",
	&"zauberecho": &"gewitter",
	&"gleichklang": &"siechtum",
	&"ruhepol": &"weitblick",
	&"reine_lehre": &"grosswild",
	&"am_abgrund": &"schwarmbrecher",
	&"geisterhaut": &"schutzwall",
}

var _tree: PassiveTreeConfig


func before_all() -> void:
	_tree = load(TREE_PATH) as PassiveTreeConfig


func _keystone(keystone_id: StringName) -> PassiveKeystoneDef:
	for keystone in _tree.keystones:
		if keystone.id == keystone_id:
			return keystone
	return null


func test_each_new_keystone_hangs_behind_its_cluster_with_one_valid_rule() -> void:
	for keystone_id: StringName in ATTACHED:
		var keystone := _keystone(keystone_id)
		assert_not_null(keystone, String(keystone_id))
		if keystone == null:
			continue
		assert_eq(keystone.attach_cluster_id, ATTACHED[keystone_id])
		assert_eq(keystone.bonus.rules.size(), 1, String(keystone_id))
		assert_eq(keystone.validate(), [] as Array[String], String(keystone_id))
		assert_true(keystone.bonus.effects.is_empty(), "keine Fähigkeits-Effekte")
		assert_eq(keystone.bonus.power_dps_factor, 1.0, "zählt nicht zur Stärke")
		assert_eq(keystone.bonus.power_ehp_factor, 1.0, "zählt nicht zur Stärke")


func test_the_start_values_follow_the_prd() -> void:
	var cold := _keystone(&"kaltes_blut").bonus.rules[0] as DamageOverTimeIntakeRule
	var echo := _keystone(&"zauberecho").bonus.rules[0] as SpellEchoRule
	var accord := _keystone(&"gleichklang").bonus.rules[0] as ElementResonanceRule
	var calm := _keystone(&"ruhepol").bonus.rules[0] as StandstillAreaRule
	var pure := _keystone(&"reine_lehre").bonus.rules[0] as EmptySlotDamageRule
	var abyss := _keystone(&"am_abgrund").bonus.rules[0] as LifeCapRule
	var ghost := _keystone(&"geisterhaut").bonus.rules[0] as LifeToBarrierRule

	assert_eq([cold.spread_ms, cold.healing_reduction_percent], [4000.0, 30.0])
	assert_eq([echo.echo_delay_ms, echo.cooldown_increase_percent], [200.0, 80.0])
	assert_eq([accord.duration_ms, accord.other_element_damage_percent], [4000.0, 20.0])
	assert_eq(accord.same_element_resistance_percent, 10.0)
	assert_eq([calm.get_area_factor(true), calm.get_area_factor(false)], [1.5, 0.75])
	assert_eq(pure.damage_percent_per_empty_slot, 12.0)
	assert_eq([abyss.life_cap_percent, abyss.damage_percent], [35.0, 40.0])
	assert_eq([ghost.remaining_max_hp, ghost.barrier_share_percent], [1.0, 60.0])


func test_at_the_abyss_and_pure_teaching_add_to_the_hit_damage() -> void:
	var rules: Array[PassiveRuleDef] = [
		_keystone(&"am_abgrund").bonus.rules[0], _keystone(&"reine_lehre").bonus.rules[0]
	]

	var with_two_empty := CharacterRules.create(rules, 2)
	var with_none := CharacterRules.create(rules, 0)

	assert_almost_eq(with_two_empty.get_hit_damage_factor(1.0, false), 1.0 + 0.4 + 0.24, TOLERANCE)
	assert_almost_eq(with_none.get_hit_damage_factor(1.0, false), 1.4, TOLERANCE)


func test_character_rules_find_each_keystone_rule() -> void:
	var rules: Array[PassiveRuleDef] = []
	for keystone_id: StringName in ATTACHED:
		rules.append(_keystone(keystone_id).bonus.rules[0])

	var character_rules := CharacterRules.create(rules)

	assert_not_null(character_rules.get_damage_intake())
	assert_not_null(character_rules.get_spell_echo())
	assert_not_null(character_rules.get_element_resonance())
	assert_not_null(character_rules.get_standstill_area())
	assert_not_null(character_rules.get_life_cap())
	assert_not_null(character_rules.get_life_to_barrier())
	assert_null(CharacterRules.create_empty().get_spell_echo())


func test_broken_rule_values_are_reported() -> void:
	var cold := DamageOverTimeIntakeRule.new()
	cold.spread_ms = 0.0
	var abyss := LifeCapRule.new()
	abyss.life_cap_percent = 0.0
	var calm := StandstillAreaRule.new()
	calm.moving_area_reduction_percent = 100.0
	var ghost := LifeToBarrierRule.new()
	ghost.barrier_share_percent = -1.0

	for rule: PassiveRuleDef in [cold, abyss, calm, ghost]:
		assert_false(rule.validate().is_empty(), rule.get_script().get_global_name())

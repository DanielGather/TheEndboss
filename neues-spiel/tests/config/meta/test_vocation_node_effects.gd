extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.2–4.4, Etappe 3): Alle 24 Knoten der drei Berufungen wirken.
# Seit PRD Zauber2 Etappe 6 sechs Berufungen mit 48 Knoten (die drei neuen prüft
# test_vocation_node_effects_zauber2.gd).
# Jeder Knoten hat einen Bonus (Pflicht, `VocationNodeDef.validate`) mit den Startwerten aus dem
# PRD: Werte, Effekte für Fähigkeiten oder eine Regel der Figur. Die Regeln prüfen sich selbst
# (Regel 8).

const TOLERANCE: float = 0.0001

var _catalog: VocationCatalog


func before_all() -> void:
	_catalog = SaveFixture.load_content().meta_progression.vocations


func _bonus(vocation_id: StringName, node_id: StringName) -> PassiveNodeBonus:
	return _catalog.find_vocation(vocation_id).find_node_def(node_id).bonus


func _rule(vocation_id: StringName, node_id: StringName) -> PassiveRuleDef:
	var rules := _bonus(vocation_id, node_id).rules
	assert_eq(rules.size(), 1, String(node_id))
	return rules[0] if not rules.is_empty() else null


func test_every_node_has_a_bonus_that_gives_something() -> void:
	var count := 0
	for vocation in _catalog.vocations:
		for node_def in vocation.nodes:
			count += 1
			assert_not_null(node_def.bonus, String(node_def.id))
			if node_def.bonus != null:
				assert_false(node_def.bonus.is_empty(), String(node_def.id))
	assert_eq(count, 48)


func test_a_node_without_bonus_is_invalid() -> void:
	var node_def := VocationFixture.node(&"ohne", &"", false)

	assert_has(node_def.validate(), "bonus fehlt (was der Knoten gibt).")


func test_the_pyromant_values() -> void:
	assert_almost_eq(_bonus(&"pyromant", &"zuendfunke").get_stats().status_power, 0.1, TOLERANCE)
	var fire := _bonus(&"pyromant", &"heisse_hand").effects[0] as DamageBonusEffect
	assert_eq(fire.percent, 8.0)
	assert_eq(fire.affected_tags, AbilityTag.Tag.FIRE)
	assert_eq(
		(_rule(&"pyromant", &"trockenes_holz") as ConditionBoostRule).burn_duration_bonus_ms, 1000.0
	)
	assert_eq(
		(_rule(&"pyromant", &"glutnest") as ConditionBoostRule).burn_damage_bonus_percent, 15.0
	)
	assert_true(_rule(&"pyromant", &"scheiterhaufen") is BurnStackRule)
	assert_eq(
		(_rule(&"pyromant", &"brandbeschleuniger") as BurningTargetDamageRule).damage_percent, 10.0
	)
	assert_almost_eq(_bonus(&"pyromant", &"funkenflug").get_stats().area_of_effect, 0.15, TOLERANCE)
	var explosion := _rule(&"pyromant", &"feuertod") as BurningDeathExplosionRule
	assert_eq(explosion.max_hp_percent, 10.0)
	assert_eq(explosion.radius_px, 110.0)


func test_the_sturmrufer_values() -> void:
	var lightning := _bonus(&"sturmrufer", &"aufgeladen").effects[0] as DamageBonusEffect
	assert_eq(lightning.percent, 8.0)
	assert_eq(lightning.affected_tags, AbilityTag.Tag.LIGHTNING)
	assert_eq(_bonus(&"sturmrufer", &"wolkenlaeufer").get_stats().move_speed, 5.0)
	assert_eq(
		(_rule(&"sturmrufer", &"dauerstrom") as ConditionBoostRule).shock_duration_bonus_ms, 2000.0
	)
	assert_eq(
		(
			(_rule(&"sturmrufer", &"ueberspannt") as ConditionBoostRule)
			. shock_crit_damage_bonus_percent
		),
		10.0
	)
	var spread := _rule(&"sturmrufer", &"sturmfront") as ShockSpreadRule
	assert_eq(spread.target_count, 2)
	assert_eq(spread.radius_px, 180.0)
	assert_almost_eq(
		_bonus(&"sturmrufer", &"wetterleuchten").get_stats().crit_chance, 0.03, TOLERANCE
	)
	assert_almost_eq(
		_bonus(&"sturmrufer", &"schneller_schlag").get_stats().cooldown_reduction, 0.05, TOLERANCE
	)
	var strike := _rule(&"sturmrufer", &"donnerschlag") as ThunderStrikeRule
	assert_eq(strike.every_nth_hit, 10)
	assert_eq(strike.damage_percent, 150.0)
	assert_eq(strike.radius_px, 70.0)
	assert_eq(strike.max_per_second, 2)


func test_the_blutmagier_values() -> void:
	assert_almost_eq(
		_bonus(&"blutmagier", &"dickes_blut").get_percent_stats().max_hp, 0.08, TOLERANCE
	)
	assert_almost_eq(_bonus(&"blutmagier", &"durst").get_stats().lifesteal, 0.005, TOLERANCE)
	var fever := _rule(&"blutmagier", &"wundfieber") as LowLifeRule
	assert_eq(
		[fever.life_threshold, fever.damage_percent, fever.lifesteal_bonus_percent],
		[0.5, 10.0, 0.0]
	)
	var teeth := _rule(&"blutmagier", &"zaehne_zeigen") as LowLifeRule
	assert_eq(
		[teeth.life_threshold, teeth.damage_percent, teeth.lifesteal_bonus_percent],
		[0.5, 0.0, 20.0]
	)
	assert_eq(
		(
			(_rule(&"blutmagier", &"schmerzrausch") as MissingLifeDamageRule)
			. damage_percent_per_missing_percent
		),
		0.5
	)
	assert_eq(_bonus(&"blutmagier", &"blutschild").get_stats().barrier, 10.0)
	assert_eq(
		(_rule(&"blutmagier", &"gerinnung") as BarrierRechargeRule).recharge_speed_percent, 20.0
	)
	assert_eq(
		(_rule(&"blutmagier", &"ueberfluss") as OverhealBarrierRule).max_barrier_life_percent, 30.0
	)


func test_the_rules_report_invalid_values() -> void:
	assert_has(ConditionBoostRule.new().validate(), "gibt nichts (alle Werte 0).")
	var boost := ConditionBoostRule.new()
	boost.burn_duration_bonus_ms = -1.0
	assert_eq(boost.validate().size(), 1)
	var low_life := LowLifeRule.new()
	low_life.life_threshold = 0.0
	assert_eq(low_life.validate().size(), 2, "Schwelle und „gibt nichts“")
	var spread := ShockSpreadRule.new()
	spread.target_count = 0
	assert_eq(spread.validate().size(), 1)
	var strike := ThunderStrikeRule.new()
	strike.every_nth_hit = 0
	strike.max_per_second = 0
	assert_eq(strike.validate().size(), 2)
	var explosion := BurningDeathExplosionRule.new()
	explosion.radius_px = 0.0
	assert_eq(explosion.validate().size(), 1)
	var rules: Array[PassiveRuleDef] = [
		BurnStackRule.new(),
		BurningDeathExplosionRule.new(),
		ShockSpreadRule.new(),
		ThunderStrikeRule.new(),
		BurningTargetDamageRule.new(),
		MissingLifeDamageRule.new(),
		BarrierRechargeRule.new(),
		OverhealBarrierRule.new(),
	]
	for rule in rules:
		assert_eq(rule.validate(), [] as Array[String], "Startwerte gültig")

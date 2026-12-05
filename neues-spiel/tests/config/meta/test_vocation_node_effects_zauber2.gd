extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.8, Etappe 6): Die 24 Knoten von Frostweber, Runenmeister
# und Seelenrufer mit den Werten aus dem PRD, und die neuen Regeln und Effekte prüfen sich selbst
# (Regel 8).

var _catalog: VocationCatalog


func before_all() -> void:
	_catalog = SaveFixture.load_content().meta_progression.vocations


func _bonus(vocation_id: StringName, node_id: StringName) -> PassiveNodeBonus:
	return _catalog.find_vocation(vocation_id).find_node_def(node_id).bonus


func _rule(vocation_id: StringName, node_id: StringName) -> PassiveRuleDef:
	var rules := _bonus(vocation_id, node_id).rules
	assert_eq(rules.size(), 1, String(node_id))
	return rules[0] if not rules.is_empty() else null


func _effect(vocation_id: StringName, node_id: StringName) -> AbilityUpgradeEffect:
	var effects := _bonus(vocation_id, node_id).effects
	assert_eq(effects.size(), 1, String(node_id))
	return effects[0] if not effects.is_empty() else null


func test_the_frostweber_values() -> void:
	var frost := _effect(&"frostweber", &"raureif") as DamageBonusEffect
	assert_eq([frost.percent, frost.affected_tags], [8.0, AbilityTag.Tag.FROST])
	assert_eq(
		(_rule(&"frostweber", &"zaeher_frost") as ConditionBoostRule).chill_decay_slow_percent, 30.0
	)
	assert_eq(
		(_rule(&"frostweber", &"langer_winter") as ConditionBoostRule).freeze_duration_bonus_ms,
		500.0
	)
	assert_eq((_rule(&"frostweber", &"eisbrecher") as FrozenTargetDamageRule).damage_percent, 15.0)
	var rain := _rule(&"frostweber", &"scherbenregen") as ShatterRainRule
	assert_eq([rain.max_hp_percent, rain.radius_px, rain.boss_hit_percent], [15.0, 120.0, 300.0])
	assert_eq(_bonus(&"frostweber", &"frostmantel").get_stats().barrier, 10.0)
	assert_eq(
		(
			(_rule(&"frostweber", &"klamme_glieder") as ChilledEnemyWeaknessRule)
			. damage_reduction_percent
		),
		8.0
	)
	var armor := _rule(&"frostweber", &"eispanzer") as FreezeBarrierRule
	assert_eq(
		[armor.barrier_percent, armor.max_per_second, armor.brittle_barrier_percent], [5.0, 4, 30.0]
	)
	assert_true(_catalog.find_vocation(&"frostweber").find_node_def(&"scherbenregen").is_core)
	assert_true(_catalog.find_vocation(&"frostweber").find_node_def(&"eispanzer").is_core)


func test_the_runenmeister_values() -> void:
	assert_true((_rule(&"runenmeister", &"schmelztiegel") as StaffRuneRule).free_merge)
	assert_eq(
		(_rule(&"runenmeister", &"runenchor") as StaffRuneRule).damage_percent_per_active_rune, 5.0
	)
	assert_eq(
		(_rule(&"runenmeister", &"leichte_last") as StaffRuneRule).cooldown_price_reduction_percent,
		20.0
	)
	assert_eq(
		(_rule(&"runenmeister", &"fairer_handel") as StaffRuneRule).damage_price_reduction_percent,
		20.0
	)
	assert_eq((_rule(&"runenmeister", &"fuenfter_platz") as StaffRuneRule).extra_support_slots, 1)
	assert_true((_rule(&"runenmeister", &"ruhige_hand") as StaffRuneRule).corruption_never_shatters)
	assert_eq((_rule(&"runenmeister", &"wortgewalt") as StaffRuneRule).rune_word_level_bonus, 1)
	assert_true((_rule(&"runenmeister", &"gebaendigte_glut") as StaffRuneRule).tames_corruption)


func test_the_seelenrufer_values() -> void:
	var damage := _effect(&"seelenrufer", &"seelenband") as DamageBonusEffect
	assert_eq([damage.percent, damage.affected_tags], [10.0, AbilityTag.Tag.COMPANION])
	assert_eq(
		(_effect(&"seelenrufer", &"rastlose_geister") as CompanionBoostEffect).attack_speed_percent,
		10.0
	)
	assert_eq((_effect(&"seelenrufer", &"geisterschar") as PackEffect).extra_spirits, 1)
	assert_eq((_effect(&"seelenrufer", &"weiter_ruf") as CompanionBoostEffect).range_percent, 20.0)
	var inherited := (_rule(&"seelenrufer", &"erbe") as StaffRuneRule).inherited_rune_ids
	for rune_id: StringName in [&"pierce", &"burst", &"swift_projectiles", &"multi_projectile"]:
		assert_has(inherited, rune_id)
	assert_does_not_have(inherited, &"ricochet", "Abpraller tut bei Geistern nichts")
	assert_does_not_have(inherited, &"seeking", "Zielsuche tut bei Geistern nichts")
	assert_eq(
		(_effect(&"seelenrufer", &"rascher_atem") as CompanionBoostEffect).reform_faster_ms, 1000.0
	)
	assert_almost_eq(
		_bonus(&"seelenrufer", &"weite_seele").get_stats().area_of_effect, 0.15, 0.0001
	)
	var back := _effect(&"seelenrufer", &"wiederkehr") as CompanionReturnEffect
	assert_eq([back.explosion_percent, back.radius_px], [200.0, 100.0])


func test_every_inherited_rune_exists() -> void:
	var runes := SaveFixture.load_content().runes
	var inherited := (_rule(&"seelenrufer", &"erbe") as StaffRuneRule).inherited_rune_ids
	for rune_id in inherited:
		assert_not_null(runes.get_support_rune(rune_id), String(rune_id))


func test_the_new_rules_and_effects_report_invalid_values() -> void:
	assert_has(StaffRuneRule.new().validate(), "gibt nichts (alle Werte leer).")
	var staff_rule := StaffRuneRule.new()
	staff_rule.cooldown_price_reduction_percent = 120.0
	assert_eq(staff_rule.validate().size(), 1)
	var weakness := ChilledEnemyWeaknessRule.new()
	weakness.damage_reduction_percent = 100.0
	assert_eq(weakness.validate().size(), 1)
	var armor := FreezeBarrierRule.new()
	armor.max_per_second = 0
	assert_eq(armor.validate().size(), 1)
	var rain := ShatterRainRule.new()
	rain.radius_px = 0.0
	assert_eq(rain.validate().size(), 1)
	assert_has(CompanionBoostEffect.new().validate(), "gibt nichts (alle Werte 0).")
	var back := CompanionReturnEffect.new()
	back.radius_px = 0.0
	assert_eq(back.validate().size(), 1)
	var boost := ConditionBoostRule.new()
	boost.chill_decay_slow_percent = 100.0
	assert_eq(boost.validate().size(), 1)
	var defaults: Array[Resource] = [
		FrozenTargetDamageRule.new(),
		ChilledEnemyWeaknessRule.new(),
		ShatterRainRule.new(),
		FreezeBarrierRule.new(),
		CompanionReturnEffect.new(),
	]
	for config in defaults:
		assert_eq(config.call("validate"), [] as Array[String], "Startwerte gültig")

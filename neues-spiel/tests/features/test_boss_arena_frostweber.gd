extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.8, Etappe 6): die Regeln des Frostwebers im Boss-Kampf
# über `BossArenaConditions.attach_player`. Ein sprödes Ziel zählt als eingefroren (Eisbrecher
# +15 %). Scherbenregen: Endet „spröde“, nimmt der Boss 300 % seines letzten Treffers (als Takt).
# Eispanzer: Wird der Boss spröde, füllt das 30 % der vollen Barriere. Klamme Glieder: weniger
# Schaden an der Figur, solange der Boss Frost auf der Leiste hat oder spröde ist. Werte aus der
# echten Config der Zustände.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const TOLERANCE: float = 0.0001

var _status: StatusEffectConfig


func before_all() -> void:
	super.before_all()
	_status = load(CONFIG_PATH) as StatusEffectConfig


func _boss() -> FakeMultiTargetBoss:
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	boss.targets = [CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS)]
	return boss


func _glue(boss: BossCharacter, rules: Array[PassiveRuleDef]) -> BossArenaConditions:
	var boost := BossFireballBoost.new()
	boost.element = Element.Kind.FROST
	var glue := BossArenaConditions.create(_status, boost, 0.0, boss, null)
	var vitals := PlayerVitals.create(100.0, null, CharacterRules.create(rules))
	vitals.set_maximums(100.0, 50.0)
	vitals.barrier = 0.0
	glue.attach_player(vitals)
	glue.advance(16.0, boss.targets)
	return glue


func _vitals_of(rules: Array[PassiveRuleDef]) -> PlayerVitals:
	var vitals := PlayerVitals.create(100.0, null, CharacterRules.create(rules))
	vitals.set_maximums(100.0, 50.0)
	vitals.barrier = 0.0
	return vitals


func _make_brittle(glue: BossArenaConditions, boss: FakeMultiTargetBoss) -> void:
	glue.register_hit(BOSS, DamageRoll.create(boss.get_max_hp(), false), false)
	assert_true(glue.get_conditions().get_target(BOSS).frost.is_brittle())


func _sum_on(ticks: Array[BossConditions.BurnTick], target_id: int) -> float:
	var total := 0.0
	for tick in ticks:
		total += tick.damage if tick.target_id == target_id else 0.0
	return total


func test_a_brittle_boss_counts_as_frozen_for_ice_breaker() -> void:
	var boss := _boss()
	var with_rule := _glue(boss, [FrozenTargetDamageRule.new()] as Array[PassiveRuleDef])
	var without := _glue(boss, [] as Array[PassiveRuleDef])
	var before := with_rule.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage
	_make_brittle(with_rule, boss)
	_make_brittle(without, boss)

	var plain := without.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage
	var boosted := with_rule.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage

	assert_almost_eq(before, 100.0, TOLERANCE, "nicht spröde: kein Zuschlag")
	assert_almost_eq(boosted, plain * 1.15, TOLERANCE)


func test_shatter_rain_hits_the_boss_when_brittle_ends() -> void:
	var boss := _boss()
	var glue := _glue(boss, [ShatterRainRule.new()] as Array[PassiveRuleDef])
	_make_brittle(glue, boss)
	glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)

	var during := glue.advance(16.0, boss.targets)
	var brittle_ms := glue.get_conditions().get_target(BOSS).frost.brittle_remaining_ms
	glue.advance(brittle_ms + 1.0, boss.targets)
	var after := glue.advance(16.0, boss.targets)
	var later := glue.advance(16.0, boss.targets)

	assert_eq(_sum_on(during, BOSS), 0.0, "solange spröde nichts")
	assert_almost_eq(_sum_on(after, BOSS), 300.0, TOLERANCE, "300 % des letzten Treffers")
	assert_eq(_sum_on(later, BOSS), 0.0, "einmal je Ende")


func test_without_shatter_rain_the_end_of_brittle_does_nothing() -> void:
	var boss := _boss()
	var glue := _glue(boss, [] as Array[PassiveRuleDef])
	_make_brittle(glue, boss)
	var brittle_ms := glue.get_conditions().get_target(BOSS).frost.brittle_remaining_ms
	glue.advance(brittle_ms + 1.0, boss.targets)

	assert_eq(_sum_on(glue.advance(16.0, boss.targets), BOSS), 0.0)


func test_ice_armor_fills_thirty_percent_when_the_boss_turns_brittle() -> void:
	var boss := _boss()
	var boost := BossFireballBoost.new()
	boost.element = Element.Kind.FROST
	var glue := BossArenaConditions.create(_status, boost, 0.0, boss, null)
	var vitals := _vitals_of([FreezeBarrierRule.new()] as Array[PassiveRuleDef])
	glue.attach_player(vitals)
	glue.advance(16.0, boss.targets)

	_make_brittle(glue, boss)
	glue.advance(16.0, boss.targets)
	glue.advance(16.0, boss.targets)

	assert_almost_eq(vitals.barrier, 15.0, TOLERANCE, "30 % von 50, einmal")


func test_numb_limbs_less_damage_while_the_boss_has_frost() -> void:
	var boss := _boss()
	var glue := _glue(boss, [ChilledEnemyWeaknessRule.new()] as Array[PassiveRuleDef])

	assert_eq(glue.weaken_player_damage(1.0), 1.0, "ohne Frost")
	glue.register_hit(BOSS, DamageRoll.create(1.0, false), false)
	assert_almost_eq(glue.weaken_player_damage(1.0), 0.92, TOLERANCE, "Frost auf der Leiste")
	_make_brittle(glue, boss)
	assert_almost_eq(glue.weaken_player_damage(1.0), 0.92, TOLERANCE, "spröde")
	assert_eq(_glue(boss, [] as Array[PassiveRuleDef]).weaken_player_damage(1.0), 1.0, "ohne Regel")

extends ArenaCombatTestCase

# Neu (PRD Berufungen und Passivbaum 5.4, Etappe 7): Die Meisterschaften an Treffern im Boss-Kampf
# über `BossArenaConditions.attach_player`: volles Leben, Krit gegen ein Ziel mit Zustand, mehr
# Zustandsstärke gegen den Boss. Werte aus der echten Config der Zustände.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const ADD: int = 10
const TOLERANCE: float = 0.0001

var _status: StatusEffectConfig
var _vitals: PlayerVitals


func before_all() -> void:
	super.before_all()
	_status = load(CONFIG_PATH) as StatusEffectConfig


func _boss_with_add() -> FakeMultiTargetBoss:
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	boss.targets = [CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS)]
	var hitbox := CircleHitbox.create(boss.get_hitbox().center + Vector2(300.0, 0.0), 20.0)
	boss.targets.append(CombatTarget.create(ADD, hitbox, CombatTarget.Kind.ADD))
	return boss


func _glue(
	element: Element.Kind, boss: BossCharacter, rules: Array[PassiveRuleDef]
) -> BossArenaConditions:
	var boost := BossFireballBoost.new()
	boost.element = element
	var glue := BossArenaConditions.create(_status, boost, 0.0, boss, null)
	_vitals = PlayerVitals.create(100.0, null, CharacterRules.create(rules))
	glue.attach_player(_vitals)
	glue.advance(16.0, boss.targets)
	return glue


func test_full_life_hits_harder_until_the_player_is_hurt() -> void:
	var rule := HitConditionDamageRule.new()
	rule.full_life_damage_percent = 15.0
	var glue := _glue(Element.Kind.FIRE, _boss_with_add(), [rule] as Array[PassiveRuleDef])

	var at_full := glue.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage
	_vitals.take_damage(10.0)
	var hurt := glue.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage

	assert_almost_eq(at_full, 115.0, TOLERANCE)
	assert_almost_eq(hurt, 100.0, TOLERANCE)


func test_a_crit_on_a_burning_target_hits_harder() -> void:
	var rule := HitConditionDamageRule.new()
	rule.conditioned_crit_damage_percent = 15.0
	var boss := _boss_with_add()
	var glue := _glue(Element.Kind.FIRE, boss, [rule] as Array[PassiveRuleDef])

	var before := glue.boost_hit(ADD, DamageRoll.create(100.0, true)).damage
	glue.register_hit(ADD, DamageRoll.create(100.0, false), false)
	var burning := glue.boost_hit(ADD, DamageRoll.create(100.0, true)).damage
	var no_crit := glue.boost_hit(ADD, DamageRoll.create(100.0, false)).damage

	assert_almost_eq(before, 100.0, TOLERANCE)
	assert_almost_eq(burning, 115.0, TOLERANCE)
	assert_almost_eq(no_crit, 100.0, TOLERANCE)


func test_the_boss_gets_its_condition_with_more_status_power() -> void:
	var rule := ConditionSpecializationRule.new()
	rule.strong_target_status_power_bonus = 0.25
	var boss := _boss_with_add()
	var glue := _glue(Element.Kind.FIRE, boss, [rule] as Array[PassiveRuleDef])

	glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)
	glue.register_hit(ADD, DamageRoll.create(100.0, false), false)

	var conditions := glue.get_conditions()
	var on_boss := conditions.get_target(BOSS).burn.get_remaining_damage()
	var on_add := conditions.get_target(ADD).burn.get_remaining_damage()
	assert_almost_eq(on_boss, on_add * 1.25, TOLERANCE)

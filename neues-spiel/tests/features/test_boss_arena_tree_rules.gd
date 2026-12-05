extends ArenaCombatTestCase

# Neu (PRD Berufungen und Passivbaum 5.1, Etappe 5): Die Regeln der neuen Cluster im Boss-Kampf über
# `BossArenaConditions.attach_player`. Großwild trifft den Boss härter, Schwarmbrecher seine Diener.
# Gewitter lässt den Schock in Prozent länger halten. Werte aus der echten Config der Zustände.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const ADD: int = 10
const TOLERANCE: float = 0.0001

var _status: StatusEffectConfig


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
	glue.attach_player(PlayerVitals.create(100.0, null, CharacterRules.create(rules)))
	glue.advance(16.0, boss.targets)
	return glue


func test_big_game_hits_the_boss_harder_and_swarm_breaker_its_servants() -> void:
	var big_game := TargetKindDamageRule.new()
	big_game.elite_damage_percent = 6.0
	big_game.boss_damage_percent = 6.0
	var swarm := TargetKindDamageRule.new()
	swarm.normal_damage_percent = 1.0
	var boss := _boss_with_add()
	var glue := _glue(Element.Kind.FIRE, boss, [big_game, swarm] as Array[PassiveRuleDef])

	var on_boss := glue.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage
	var on_add := glue.boost_hit(ADD, DamageRoll.create(100.0, false)).damage

	assert_almost_eq(on_boss, 106.0, TOLERANCE)
	assert_almost_eq(on_add, 101.0, TOLERANCE)


func test_thunderstorm_lengthens_the_shock_on_the_boss() -> void:
	var storm := ConditionBoostRule.new()
	storm.shock_duration_bonus_percent = 10.0
	var boss := _boss_with_add()
	var glue := _glue(Element.Kind.LIGHTNING, boss, [storm] as Array[PassiveRuleDef])

	glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)

	assert_almost_eq(
		glue.get_conditions().get_target(BOSS).shock.remaining_ms,
		_status.shock_duration_ms * 1.1,
		TOLERANCE
	)

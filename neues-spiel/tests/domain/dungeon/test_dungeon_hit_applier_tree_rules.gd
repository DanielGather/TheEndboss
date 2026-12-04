extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.1, Etappe 5): Die Regeln der neuen Cluster im Dungeon über
# `DungeonHitApplier.attach_player`. Großwild trifft Elite härter, Schwarmbrecher alle anderen,
# nicht die Takte. Gewitter lässt den Schock in Prozent länger halten, vor den Millisekunden von
# Dauerstrom.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TOLERANCE: float = 0.0001
const ENEMY_HP: float = 10000.0

var _content: DungeonContent
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func before_each() -> void:
	_horde = EnemyHorde.new()
	var budget := LifestealBudget.new()
	budget.refill(0.0, 1000000.0, _content.lifesteal_rules)
	_applier = DungeonHitApplier.create(_horde, HitNumberDisplay.new(), budget, _content)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _attach(rules: Array[PassiveRuleDef]) -> void:
	_applier.attach_player(PlayerVitals.create(100.0, null, CharacterRules.create(rules)))


func _spawn(position: Vector2, is_elite: bool = false) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	if is_elite:
		enemy.elite = EliteInfo.new()
	return enemy


func _hit(enemy: DungeonEnemy, kind: Element.Kind, amount: float = 100.0) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = kind
	hit.source_ability_id = &"firewave"
	return hit


func _apply_one(hit: AbilityHit) -> void:
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


func _target_rule(normal: float, strong: float) -> TargetKindDamageRule:
	var rule := TargetKindDamageRule.new()
	rule.normal_damage_percent = normal
	rule.elite_damage_percent = strong
	rule.boss_damage_percent = strong
	return rule


func test_big_game_hits_elites_harder_and_swarm_breaker_the_others() -> void:
	_attach([_target_rule(0.0, 6.0), _target_rule(1.0, 0.0)] as Array[PassiveRuleDef])
	var normal := _spawn(Vector2(500.0, 500.0))
	var elite := _spawn(Vector2(900.0, 500.0), true)

	_apply_one(_hit(normal, Element.Kind.NONE))
	_apply_one(_hit(elite, Element.Kind.NONE))

	assert_almost_eq(ENEMY_HP - normal.hp, 101.0, TOLERANCE, "Schwarmbrecher +1 %")
	assert_almost_eq(ENEMY_HP - elite.hp, 106.0, TOLERANCE, "Großwild +6 %")


func test_the_target_bonus_does_not_reach_the_ticks() -> void:
	_attach([_target_rule(10.0, 0.0)] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))
	var tick := _hit(enemy, Element.Kind.FIRE)
	tick.is_burn = true

	_apply_one(tick)

	assert_almost_eq(ENEMY_HP - enemy.hp, 100.0, TOLERANCE)


func test_thunderstorm_lengthens_the_shock_in_percent_before_long_current() -> void:
	var storm := ConditionBoostRule.new()
	storm.shock_duration_bonus_percent = 10.0
	var current := ConditionBoostRule.new()
	current.shock_duration_bonus_ms = 2000.0
	_attach([storm, current] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))

	_apply_one(_hit(enemy, Element.Kind.LIGHTNING))

	var config := _content.status_effects
	assert_almost_eq(
		enemy.conditions.shock.remaining_ms, config.shock_duration_ms * 1.1 + 2000.0, TOLERANCE
	)

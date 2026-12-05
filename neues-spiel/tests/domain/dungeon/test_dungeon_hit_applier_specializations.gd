extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.4, Etappe 7): Die Meisterschaften an Treffern im Dungeon über
# `DungeonHitApplier.attach_player`: volles Leben, Gegner um die Figur, Krit gegen Gegner mit
# Zustand, zwei Zustände, mehr Zustandsstärke für Krits und gegen Elite.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TOLERANCE: float = 0.0001
const ENEMY_HP: float = 100000.0
const PLAYER_AT: Vector2 = Vector2(2500.0, 1500.0)

var _content: DungeonContent
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator
var _vitals: PlayerVitals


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
	_vitals = PlayerVitals.create(100.0, null, CharacterRules.create(rules))
	_applier.attach_player(_vitals)


func _spawn(position: Vector2, is_elite: bool = false) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	if is_elite:
		enemy.elite = EliteInfo.new()
	return enemy


## Der Schaden eines Treffers am Gegner.
func _damage_of(
	enemy: DungeonEnemy,
	kind: Element.Kind = Element.Kind.NONE,
	is_crit: bool = false,
	amount: float = 100.0
) -> float:
	var hit := AbilityHit.create(str(enemy.id), amount, is_crit)
	hit.element = kind
	hit.source_ability_id = &"firewave"
	var before := enemy.hp
	_applier.apply(
		[hit] as Array[AbilityHit],
		PLAYER_AT,
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)
	return before - enemy.hp


func test_full_life_hits_harder_until_the_player_is_hurt() -> void:
	var rule := HitConditionDamageRule.new()
	rule.full_life_damage_percent = 15.0
	_attach([rule] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))

	var at_full := _damage_of(enemy)
	_vitals.take_damage(10.0)
	var hurt := _damage_of(enemy)

	assert_almost_eq(at_full, 115.0, TOLERANCE)
	assert_almost_eq(hurt, 100.0, TOLERANCE)


func test_enemies_around_the_player_raise_the_damage() -> void:
	var rule := HitConditionDamageRule.new()
	rule.nearby_enemy_damage_percent = 1.0
	rule.nearby_radius_px = 200.0
	rule.nearby_max_percent = 15.0
	_attach([rule] as Array[PassiveRuleDef])
	var far := _spawn(Vector2(500.0, 500.0))
	for offset: Vector2 in [Vector2(50.0, 0.0), Vector2(0.0, 80.0), Vector2(-120.0, 0.0)]:
		_spawn(PLAYER_AT + offset)

	assert_almost_eq(_damage_of(far), 103.0, TOLERANCE, "drei Gegner nah, einer fern")


func test_crits_on_enemies_with_a_condition_and_two_conditions_hit_harder() -> void:
	var crit_rule := HitConditionDamageRule.new()
	crit_rule.conditioned_crit_damage_percent = 15.0
	var multi_rule := HitConditionDamageRule.new()
	multi_rule.multi_condition_damage_percent = 15.0
	_attach([crit_rule, multi_rule] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))

	var crit_without := _damage_of(enemy, Element.Kind.FIRE, true)
	var crit_burning := _damage_of(enemy, Element.Kind.LIGHTNING, true)
	var two_conditions := _damage_of(enemy, Element.Kind.NONE, false)

	assert_almost_eq(crit_without, 100.0, TOLERANCE, "der erste Treffer legt den Brand erst auf")
	assert_almost_eq(crit_burning, 115.0, TOLERANCE, "Krit gegen den brennenden Gegner")
	assert_true(enemy.conditions.shock.is_shocked())
	assert_almost_eq(two_conditions, 115.0, TOLERANCE, "brennt und ist geschockt")


func test_crits_and_elites_get_more_status_power() -> void:
	var rule := ConditionSpecializationRule.new()
	rule.crit_status_power_bonus = 0.5
	rule.strong_target_status_power_bonus = 0.25
	_attach([rule] as Array[PassiveRuleDef])
	var plain := _spawn(Vector2(500.0, 500.0))
	var crit := _spawn(Vector2(900.0, 500.0))
	var elite := _spawn(Vector2(1300.0, 500.0), true)

	_damage_of(plain, Element.Kind.FIRE, false)
	_damage_of(crit, Element.Kind.FIRE, true)
	_damage_of(elite, Element.Kind.FIRE, false)

	var plain_burn := plain.conditions.burn.get_remaining_damage()
	assert_gt(plain_burn, 0.0)
	assert_gt(crit.conditions.burn.get_remaining_damage(), plain_burn * 1.4)
	assert_gt(elite.conditions.burn.get_remaining_damage(), plain_burn * 1.2)

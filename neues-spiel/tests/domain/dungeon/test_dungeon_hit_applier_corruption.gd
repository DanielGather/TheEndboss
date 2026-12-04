extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 7): die gewöhnlichen Zusatzboni verderbter
# Runen im Dungeon (`DungeonHitApplier`). Sie wirken nur an Treffern, die die Form des Zaubers
# tragen (`AbilityHit.corruption`), nie an Brand-Takten. Zahlen aus den Unterklassen in der echten
# `rune_corruption_config.tres` nachgerechnet; der Testgegner hat keine Resistenzen.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const CORRUPTION_PATH: String = "res://src/config/runes/corruption/rune_corruption_config.tres"
const ENEMY_HP: float = 10000.0
const TOLERANCE: float = 0.0001

var _content: DungeonContent
var _corruption: RuneCorruptionConfig
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent
	_corruption = load(CORRUPTION_PATH) as RuneCorruptionConfig


func before_each() -> void:
	_horde = EnemyHorde.new()
	_applier = DungeonHitApplier.create(
		_horde, HitNumberDisplay.new(), LifestealBudget.new(), _content
	)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_run.start()
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _spawn(is_elite: bool = false) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = null
	var elite: EliteInfo = null
	if is_elite:
		elite = EliteInfo.create([] as Array[AffixDef], _content.elite, 1.0)
	var enemy := _horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng, elite)
	enemy.has_entered_world = true
	return enemy


## Die Form mit diesen Boni (Kennung -> gewürfeltes Element).
func _shape(bonuses: Dictionary[StringName, Element.Kind]) -> CorruptionShape:
	var shape := CorruptionShape.new()
	for bonus_id: StringName in bonuses:
		_corruption.get_bonus(bonus_id).add_to(shape, bonuses[bonus_id])
	return shape


func _hit(
	enemy: DungeonEnemy,
	shape: CorruptionShape,
	amount: float = 100.0,
	element := Element.Kind.FIRE,
	is_crit: bool = false
) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount, is_crit)
	hit.element = element
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	hit.corruption = shape
	return hit


func _apply(hits: Array[AbilityHit]) -> float:
	var character := AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0)
	return _applier.apply(hits, Vector2(2500.0, 1500.0), character, _unlocked, _run)


func _bonus(bonus_id: StringName) -> CorruptionBonusDef:
	return _corruption.get_bonus(bonus_id)


func test_first_strike_only_hits_harder_at_full_life() -> void:
	var enemy := _spawn()
	var shape := _shape({&"first_strike": Element.Kind.NONE})
	var factor := (
		1.0 + (_bonus(&"first_strike") as FirstStrikeBonusDef).damage_bonus_percent / 100.0
	)

	_apply([_hit(enemy, shape)] as Array[AbilityHit])
	var after_first := enemy.hp
	_apply([_hit(enemy, shape)] as Array[AbilityHit])

	assert_almost_eq(ENEMY_HP - after_first, 100.0 * factor, TOLERANCE)
	assert_almost_eq(after_first - enemy.hp, 100.0, TOLERANCE, "nicht mehr voll")


func test_big_game_hunter_hits_elites_harder_and_normal_enemies_softer() -> void:
	var normal := _spawn()
	var elite := _spawn(true)
	var shape := _shape({&"big_game_hunter": Element.Kind.NONE})
	var hunter := _bonus(&"big_game_hunter") as BigGameHunterBonusDef

	_apply([_hit(normal, shape), _hit(elite, shape)] as Array[AbilityHit])

	var normal_factor := 1.0 - hunter.normal_damage_price_percent / 100.0
	var strong_factor := 1.0 + hunter.strong_damage_bonus_percent / 100.0
	assert_almost_eq(ENEMY_HP - normal.hp, 100.0 * normal_factor, TOLERANCE)
	assert_almost_eq(ENEMY_HP - elite.hp, 100.0 * strong_factor, TOLERANCE)


func test_coup_de_grace_kills_an_enemy_left_below_the_threshold() -> void:
	var grace := _bonus(&"coup_de_grace") as CoupDeGraceBonusDef
	var enemy := _spawn()
	enemy.hp = ENEMY_HP * (grace.life_threshold_percent / 100.0) + 50.0
	var survivor := _spawn()
	survivor.hp = ENEMY_HP * (grace.life_threshold_percent / 100.0) + 150.0
	var shape := _shape({&"coup_de_grace": Element.Kind.NONE})

	_apply([_hit(enemy, shape), _hit(survivor, shape)] as Array[AbilityHit])

	assert_true(enemy.is_dying(), "unter der Schwelle nach dem Treffer")
	assert_eq(enemy.killed_by_ability_id, AbilityHit.SOURCE_FIREBALL)
	assert_false(survivor.is_dying(), "über der Schwelle")
	assert_eq(_run.get_damage_dealt(), ENEMY_HP * grace.life_threshold_percent / 100.0 + 150.0)


func test_without_a_bonus_no_hit_executes() -> void:
	var enemy := _spawn()
	enemy.hp = 60.0

	_apply([_hit(enemy, null, 10.0)] as Array[AbilityHit])

	assert_almost_eq(enemy.hp, 50.0, TOLERANCE)


func test_afterburner_makes_burn_and_shock_last_longer() -> void:
	var burning := _spawn()
	var shocked := _spawn()
	var shape := _shape({&"afterburner": Element.Kind.NONE})
	var factor := (
		1.0 + (_bonus(&"afterburner") as AfterburnerBonusDef).duration_bonus_percent / 100.0
	)

	_apply(
		(
			[
				_hit(burning, shape),
				_hit(shocked, shape, 100.0, Element.Kind.LIGHTNING),
			]
			as Array[AbilityHit]
		)
	)

	var rules := _content.status_effects
	assert_almost_eq(
		burning.conditions.burn.remaining_ms, rules.burn_duration_ms * factor, TOLERANCE
	)
	assert_almost_eq(
		shocked.conditions.shock.remaining_ms, rules.shock_duration_ms * factor, TOLERANCE
	)


func test_afterburner_makes_the_freeze_last_longer() -> void:
	var enemy := _spawn()
	var shape := _shape({&"afterburner": Element.Kind.NONE})
	var factor := (
		1.0 + (_bonus(&"afterburner") as AfterburnerBonusDef).duration_bonus_percent / 100.0
	)
	var rules := _content.status_effects
	enemy.conditions.chill.chill = EnemyChill.MAX_CHILL - 0.0001

	_apply([_hit(enemy, shape, 100.0, Element.Kind.FROST)] as Array[AbilityHit])

	assert_true(enemy.conditions.chill.is_frozen())
	assert_almost_eq(
		enemy.conditions.chill.freeze_remaining_ms, rules.freeze_duration_ms * factor, TOLERANCE
	)


func test_an_imprint_of_another_element_adds_its_share_and_its_condition() -> void:
	var enemy := _spawn()
	var shape := _shape({&"element_imprint": Element.Kind.LIGHTNING})
	var share := (_bonus(&"element_imprint") as ElementImprintBonusDef).damage_share_percent / 100.0

	_apply([_hit(enemy, shape)] as Array[AbilityHit])

	assert_almost_eq(ENEMY_HP - enemy.hp, 100.0 * (1.0 + share), TOLERANCE)
	assert_true(enemy.conditions.burn.is_burning(), "Feuer des Zaubers")
	assert_true(enemy.conditions.shock.is_shocked(), "Blitz der Prägung")


func test_an_imprint_of_the_spell_element_only_hits_harder() -> void:
	var enemy := _spawn()
	var shape := _shape({&"element_imprint": Element.Kind.FROST})
	var share := (_bonus(&"element_imprint") as ElementImprintBonusDef).damage_share_percent / 100.0

	_apply([_hit(enemy, shape, 100.0, Element.Kind.FROST)] as Array[AbilityHit])

	assert_almost_eq(ENEMY_HP - enemy.hp, 100.0 * (1.0 + share), TOLERANCE)
	assert_false(enemy.conditions.shock.is_shocked())
	assert_false(enemy.conditions.burn.is_burning())


func test_blood_spring_heals_per_kill_at_most_five_times_a_second() -> void:
	var spring := _bonus(&"blood_spring") as BloodSpringBonusDef
	var shape := _shape({&"blood_spring": Element.Kind.NONE})
	var hits: Array[AbilityHit] = []
	for kill_index in spring.max_triggers_per_second + 2:
		hits.append(_hit(_spawn(), shape, ENEMY_HP * 2.0))
	var vitals := PlayerVitals.create(1000.0)
	vitals.take_damage(500.0)

	_apply(hits)
	_applier.heal_by_lifesteal(0.0, vitals, Vector2.ZERO)

	var expected := 1000.0 * spring.heal_percent / 100.0 * spring.max_triggers_per_second
	assert_almost_eq(vitals.hp, 500.0 + expected, TOLERANCE)


func test_burn_ticks_neither_kill_for_blood_spring_nor_get_bonuses() -> void:
	var enemy := _spawn()
	var shape := _shape({&"blood_spring": Element.Kind.NONE, &"first_strike": Element.Kind.NONE})
	var tick := _hit(enemy, shape, ENEMY_HP * 2.0)
	tick.is_burn = true
	var vitals := PlayerVitals.create(1000.0)
	vitals.take_damage(500.0)

	_apply([tick] as Array[AbilityHit])
	_applier.heal_by_lifesteal(0.0, vitals, Vector2.ZERO)

	assert_eq(vitals.hp, 500.0)


func test_shield_spark_returns_barrier_per_kill() -> void:
	var spark := _bonus(&"shield_spark") as ShieldSparkBonusDef
	var shape := _shape({&"shield_spark": Element.Kind.NONE})
	var vitals := PlayerVitals.create(1000.0)
	vitals.set_maximums(1000.0, 400.0)
	vitals.take_damage(300.0)

	_apply([_hit(_spawn(), shape, ENEMY_HP * 2.0)] as Array[AbilityHit])
	_applier.heal_by_lifesteal(0.0, vitals, Vector2.ZERO)

	assert_almost_eq(vitals.barrier, 100.0 + 400.0 * spark.barrier_percent / 100.0, TOLERANCE)


func test_gold_vein_marks_crits_for_the_loot() -> void:
	var enemy := _spawn()
	var shape := _shape({&"gold_vein": Element.Kind.NONE})
	var chance := (_bonus(&"gold_vein") as GoldVeinBonusDef).drop_chance_percent / 100.0

	_apply(
		[_hit(enemy, shape, 10.0, Element.Kind.FIRE, true), _hit(enemy, shape)] as Array[AbilityHit]
	)

	var rolls := _run.take_gold_rolls()
	assert_eq(rolls.size(), 1, "nur der Krit")
	assert_almost_eq(rolls[0].chance, chance, TOLERANCE)
	assert_eq(rolls[0].position, enemy.position)
	assert_eq(_run.take_gold_rolls().size(), 0)

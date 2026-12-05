extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.8, Etappe 6): die Regeln des Frostwebers im Dungeon über
# `DungeonHitApplier.attach_player`. Eisbrecher (+15 % gegen eingefrorene), Kälte verfällt
# langsamer, Einfrieren hält länger, Scherbenregen (stirbt oder taut ein eingefrorener Gegner: 15 %
# seines Lebens als Frostschaden im Umkreis 120, nicht an ihm selbst), Eispanzer (jedes Einfrieren
# füllt 5 % der vollen Barriere, höchstens viermal je Sekunde) und Klamme Glieder (unterkühlte
# Gegner machen 8 % weniger Schaden). Werte aus der echten Config der Zustände.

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
	_applier = DungeonHitApplier.create(
		_horde, HitNumberDisplay.new(), LifestealBudget.new(), _content
	)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _attach(rules: Array[PassiveRuleDef]) -> PlayerVitals:
	var vitals := PlayerVitals.create(100.0, null, CharacterRules.create(rules))
	vitals.set_maximums(100.0, 100.0)
	vitals.barrier = 0.0
	_applier.attach_player(vitals)
	return vitals


func _spawn(position: Vector2) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, kind: Element.Kind, amount: float) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = kind
	return hit


func _apply(hit: AbilityHit) -> void:
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


func _freezing_damage() -> float:
	return EnemyChill.MAX_CHILL / _content.status_effects.chill_buildup_factor * ENEMY_HP


func _freeze(enemy: DungeonEnemy) -> void:
	_apply(_hit(enemy, Element.Kind.FROST, _freezing_damage()))
	enemy.hp = ENEMY_HP
	assert_true(enemy.conditions.chill.is_frozen())


func _rain() -> ShatterRainRule:
	return ShatterRainRule.new()


func test_ice_breaker_deals_more_damage_to_a_frozen_enemy() -> void:
	_attach([FrozenTargetDamageRule.new()] as Array[PassiveRuleDef])
	var frozen := _spawn(Vector2(500.0, 500.0))
	var thawed := _spawn(Vector2(1500.0, 500.0))
	_freeze(frozen)

	_apply(_hit(frozen, Element.Kind.NONE, 100.0))
	_apply(_hit(thawed, Element.Kind.NONE, 100.0))

	assert_almost_eq(ENEMY_HP - frozen.hp, 115.0, TOLERANCE)
	assert_almost_eq(ENEMY_HP - thawed.hp, 100.0, TOLERANCE)


func test_slower_chill_decay_and_a_longer_freeze() -> void:
	var boost := ConditionBoostRule.new()
	boost.chill_decay_slow_percent = 30.0
	boost.freeze_duration_bonus_ms = 500.0
	_attach([boost] as Array[PassiveRuleDef])
	var status := _content.status_effects
	var cold := _spawn(Vector2(500.0, 500.0))
	var frozen := _spawn(Vector2(1500.0, 500.0))
	_apply(_hit(cold, Element.Kind.FROST, 50.0 / status.chill_buildup_factor * ENEMY_HP))
	_freeze(frozen)

	assert_almost_eq(
		frozen.conditions.chill.freeze_remaining_ms, status.freeze_duration_ms + 500.0, TOLERANCE
	)
	var before := cold.conditions.chill.chill
	cold.conditions.chill.advance(status.chill_decay_delay_ms + 1000.0)
	assert_almost_eq(
		before - cold.conditions.chill.chill,
		status.chill_decay_per_s * 0.7,
		TOLERANCE,
		"30 % langsamer"
	)


func test_shatter_rain_when_a_frozen_enemy_dies() -> void:
	_attach([_rain()] as Array[PassiveRuleDef])
	var frozen := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(600.0, 500.0))
	var far := _spawn(Vector2(800.0, 500.0))
	_freeze(frozen)
	frozen.hp = 50.0

	_apply(_hit(frozen, Element.Kind.NONE, 100.0))

	assert_true(frozen.is_dying())
	assert_almost_eq(ENEMY_HP - near.hp, ENEMY_HP * 0.15, TOLERANCE, "15 % seines Lebens")
	assert_gt(near.conditions.chill.chill, 0.0, "Frostschaden kühlt")
	assert_eq(far.hp, ENEMY_HP, "außerhalb des Umkreises 120")


func test_no_shatter_rain_from_an_enemy_that_dies_unfrozen_or_without_the_rule() -> void:
	_attach([_rain()] as Array[PassiveRuleDef])
	var plain := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(600.0, 500.0))
	plain.hp = 50.0
	_apply(_hit(plain, Element.Kind.NONE, 100.0))
	assert_eq(near.hp, ENEMY_HP, "nicht eingefroren")

	_attach([] as Array[PassiveRuleDef])
	var frozen := _spawn(Vector2(1500.0, 500.0))
	var other := _spawn(Vector2(1600.0, 500.0))
	_freeze(frozen)
	frozen.hp = 50.0
	_apply(_hit(frozen, Element.Kind.NONE, 100.0))
	assert_eq(other.hp, ENEMY_HP, "ohne Scherbenregen")


func test_shatter_rain_when_a_frozen_enemy_thaws() -> void:
	_attach([_rain()] as Array[PassiveRuleDef])
	var frozen := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(600.0, 500.0))
	near.get_def().move_speed_px = 0.0
	_freeze(frozen)
	var player := CircleHitbox.create(Vector2(5000.0, 5000.0), 20.0)
	var config := DungeonConfigFixture.build_config()

	var rain: Array[AbilityHit] = []
	var elapsed_ms := 0.0
	while elapsed_ms <= _content.status_effects.freeze_duration_ms + 100.0:
		var step := _horde.update(100.0, player, config, _rng)
		for hit in step.burn_hits:
			if hit.target_id == str(near.id):
				rain.append(hit)
		assert_true(
			step.burn_hits.all(
				func(hit: AbilityHit) -> bool: return hit.target_id != str(frozen.id)
			)
		)
		elapsed_ms += 100.0

	assert_false(frozen.conditions.chill.is_frozen(), "aufgetaut")
	assert_eq(rain.size(), 1, "einmal je Auftauen")
	if not rain.is_empty():
		assert_almost_eq(rain[0].amount, ENEMY_HP * 0.15, TOLERANCE)
		assert_eq(rain[0].element, Element.Kind.FROST)


## Wie die Frostlanze: Ein Treffer zersplittert den eingefrorenen Gegner (zählt als Auftauen) und
## tötet ihn im selben Bild, danach fünf Bilder. Gibt zurück, wie viel Leben der Nachbar verlor und
## wie viele Treffer danach noch aus der Horde kamen.
func _shatter_to_death(rules: Array[PassiveRuleDef]) -> Vector2:
	_attach(rules)
	var frozen := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(600.0, 500.0))
	near.get_def().move_speed_px = 0.0
	_freeze(frozen)
	frozen.hp = 50.0
	var lance := _hit(frozen, Element.Kind.NONE, 100.0)
	lance.shatter_share = 0.6
	lance.shatter_radius_px = 120.0
	_apply(lance)
	assert_true(frozen.is_dying())
	var player := CircleHitbox.create(Vector2(5000.0, 5000.0), 20.0)
	var config := DungeonConfigFixture.build_config()
	var later_hits := 0
	for _frame in 5:
		later_hits += _horde.update(100.0, player, config, _rng).burn_hits.size()
	return Vector2(ENEMY_HP - near.hp, later_hits)


func test_a_frozen_enemy_shattered_to_death_rains_only_once() -> void:
	var without := _shatter_to_death([] as Array[PassiveRuleDef])
	before_each()
	var with_rain := _shatter_to_death([_rain()] as Array[PassiveRuleDef])

	assert_almost_eq(with_rain.x - without.x, ENEMY_HP * 0.15, TOLERANCE, "einmal beim Tod")
	assert_eq(with_rain.y, 0.0, "kein zweiter Regen über das Auftauen")


func test_ice_armor_fills_the_barrier_four_times_a_second() -> void:
	var vitals := _attach([FreezeBarrierRule.new()] as Array[PassiveRuleDef])

	for index in 6:
		_freeze(_spawn(Vector2(300.0 + index * 300.0, 500.0)))

	assert_almost_eq(vitals.barrier, 4.0 * 5.0, TOLERANCE, "5 % von 100, höchstens viermal")


func test_ice_armor_counts_its_second_sliding() -> void:
	var vitals := PlayerVitals.create(100.0, null, CharacterRules.create_empty())
	vitals.set_maximums(100.0, 100.0)
	vitals.barrier = 0.0
	var armor := IceArmor.create(FreezeBarrierRule.new())

	for _index in 5:
		armor.on_frozen(vitals, 0.0)
	assert_almost_eq(vitals.barrier, 20.0, TOLERANCE)
	armor.on_frozen(vitals, 999.0)
	assert_almost_eq(vitals.barrier, 20.0, TOLERANCE, "noch dieselbe Sekunde")
	armor.on_frozen(vitals, 1000.0)
	assert_almost_eq(vitals.barrier, 25.0, TOLERANCE, "eine Sekunde später wieder")
	assert_eq(IceArmor.create(null).on_frozen(vitals, 5000.0), 0.0, "ohne Regel nichts")


func _melee_damage_of_a_chilled_enemy(rules: Array[PassiveRuleDef]) -> float:
	before_each()
	_attach(rules)
	var player := CircleHitbox.create(Vector2(500.0, 500.0), 20.0)
	var enemy := _spawn(Vector2(500.0, 500.0))
	_apply(
		_hit(
			enemy,
			Element.Kind.FROST,
			50.0 / _content.status_effects.chill_buildup_factor * ENEMY_HP
		)
	)
	var damage := 0.0
	for _step in 10:
		damage += (
			_horde.update(100.0, player, DungeonConfigFixture.build_config(), _rng).damage_to_player
		)
	assert_true(enemy.conditions.chill.is_chilled(), "Testvoraussetzung: noch unterkühlt")
	return damage


func test_numb_limbs_chilled_enemies_deal_less_damage() -> void:
	var plain := _melee_damage_of_a_chilled_enemy([] as Array[PassiveRuleDef])
	var weakened := _melee_damage_of_a_chilled_enemy(
		[ChilledEnemyWeaknessRule.new()] as Array[PassiveRuleDef]
	)

	assert_gt(plain, 0.0, "Testvoraussetzung: er greift an")
	assert_almost_eq(weakened, plain * 0.92, TOLERANCE)

extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.1, Etappe 1): Treffer der Frostlanze im Dungeon. Sie
# füllen doppelt so viel Kälte wie ein gewöhnlicher Frost-Treffer; trifft die Lanze einen
# eingefrorenen Gegner, zerspringt das Eis: 60 % des Treffers als Frostschaden im Umkreis 120 (auch
# am Getroffenen), das Einfrieren endet. Die Scherben zersplittern selbst nicht. Werte aus der
# echten Config.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const ENEMY_HP: float = 10000.0
const TOLERANCE: float = 0.0001


class RecordingNumbers:
	extends HitNumberDisplay
	var amounts: Array[float] = []

	func show_number(
		_number_position: Vector2, amount: float, _kind: DamageNumberKind.Kind
	) -> void:
		amounts.append(amount)


var _content: DungeonContent
var _lance: FrostLanceConfig
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent
	_lance = load(LANCE_PATH) as FrostLanceConfig


func before_each() -> void:
	_horde = EnemyHorde.new()
	_applier = DungeonHitApplier.create(
		_horde, RecordingNumbers.new(), LifestealBudget.new(), _content
	)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _spawn(position: Vector2) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _frost_hit(enemy: DungeonEnemy, amount: float) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = Element.Kind.FROST
	hit.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
	return hit


## Ein direkter Treffer der Lanze: doppelte Kälte, Zersplittern aus der Config.
func _lance_hit(enemy: DungeonEnemy, amount: float) -> AbilityHit:
	var hit := _frost_hit(enemy, amount)
	hit.chill_factor = _lance.chill_factor
	hit.shatter_share = _lance.shatter_damage_percent / 100.0
	hit.shatter_radius_px = _lance.shatter_radius_px
	return hit


func _apply(hit: AbilityHit) -> void:
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


func _cold_of(damage: float) -> float:
	return damage / ENEMY_HP * _content.status_effects.chill_buildup_factor


func _freeze(enemy: DungeonEnemy) -> void:
	_apply(
		_frost_hit(
			enemy, EnemyChill.MAX_CHILL / _content.status_effects.chill_buildup_factor * ENEMY_HP
		)
	)
	enemy.hp = ENEMY_HP
	assert_true(enemy.conditions.chill.is_frozen())


func test_a_lance_hit_fills_twice_the_cold_of_a_frost_hit() -> void:
	var plain := _spawn(Vector2(500.0, 500.0))
	var lanced := _spawn(Vector2(1500.0, 500.0))

	_apply(_frost_hit(plain, 100.0))
	_apply(_lance_hit(lanced, 100.0))

	assert_almost_eq(plain.conditions.chill.chill, _cold_of(100.0), TOLERANCE)
	assert_almost_eq(lanced.conditions.chill.chill, 2.0 * _cold_of(100.0), TOLERANCE)


func test_a_lance_on_a_frozen_enemy_shatters_the_ice_around_it() -> void:
	var frozen := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(500.0 + _lance.shatter_radius_px - 10.0, 500.0))
	var far := _spawn(Vector2(900.0, 500.0))
	_freeze(frozen)

	_apply(_lance_hit(frozen, 100.0))

	var shard := 100.0 * _lance.shatter_damage_percent / 100.0
	assert_almost_eq(frozen.hp, ENEMY_HP - 100.0 - shard, TOLERANCE, "Lanze und Scherbe")
	assert_almost_eq(near.hp, ENEMY_HP - shard, TOLERANCE)
	assert_eq(far.hp, ENEMY_HP, "außerhalb des Umkreises")
	assert_false(frozen.conditions.chill.is_frozen(), "das Einfrieren endet")
	assert_eq(frozen.conditions.chill.chill, 0.0)
	assert_gt(frozen.conditions.chill.immunity_remaining_ms, 0.0, "wie beim Auftauen")


func test_a_lance_on_an_enemy_that_is_not_frozen_does_not_shatter() -> void:
	var target := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(560.0, 500.0))

	_apply(_lance_hit(target, 100.0))

	assert_almost_eq(target.hp, ENEMY_HP - 100.0, TOLERANCE)
	assert_eq(near.hp, ENEMY_HP)


func test_the_shards_are_frost_and_do_not_shatter_other_frozen_enemies() -> void:
	var frozen := _spawn(Vector2(500.0, 500.0))
	var also_frozen := _spawn(Vector2(560.0, 500.0))
	_freeze(frozen)
	_freeze(also_frozen)

	_apply(_lance_hit(frozen, 100.0))

	assert_true(also_frozen.conditions.chill.is_frozen(), "Scherben zersplittern nicht")
	assert_almost_eq(
		also_frozen.hp, ENEMY_HP - 100.0 * _lance.shatter_damage_percent / 100.0, TOLERANCE
	)


func test_a_plain_frost_hit_on_a_frozen_enemy_does_not_shatter() -> void:
	var frozen := _spawn(Vector2(500.0, 500.0))
	_freeze(frozen)

	_apply(_frost_hit(frozen, 100.0))

	assert_true(frozen.conditions.chill.is_frozen())
	assert_almost_eq(frozen.hp, ENEMY_HP - 100.0, TOLERANCE)

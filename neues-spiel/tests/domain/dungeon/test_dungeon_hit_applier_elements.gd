extends GutTest

# Neu (PRD Elemente und Zustände 5.1 und 5.3, Etappe 2): Der Elementfaktor wirkt in
# `DungeonHitApplier.apply` nach Mantel, Versengen und Brennpunkt. Ein Brand-Takt bekommt keinen
# zweiten Faktor (sein Schaden stammt aus einem Treffer, der ihn schon hatte); Feuerpfützen und
# Aschefelder rechnen mit dem Schaden vor den Gegner-Faktoren und bekommen ihn (Entscheidung
# 03.12.2026). Die Schadenszahl zeigt Schwäche und Resistenz als eigene Art.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TOLERANCE: float = 0.0001


class RecordingNumbers:
	extends HitNumberDisplay
	var amounts: Array[float] = []
	var kinds: Array[DamageNumberKind.Kind] = []

	func show_number(_number_position: Vector2, amount: float, kind: DamageNumberKind.Kind) -> void:
		amounts.append(amount)
		kinds.append(kind)


var _content: DungeonContent
var _horde: EnemyHorde
var _numbers: RecordingNumbers
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func before_each() -> void:
	_horde = EnemyHorde.new()
	_numbers = RecordingNumbers.new()
	_applier = DungeonHitApplier.create(_horde, _numbers, LifestealBudget.new(), _content)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


## Ein Gegner mit viel Leben (stirbt nicht) und diesen Werten (Feuer, Frost, Blitz).
func _spawn(resistances: ElementResistances) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 10000.0
	enemy_def.resistances = resistances
	return _horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng)


func _hit(enemy: DungeonEnemy, kind: Element.Kind, is_crit: bool = false) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), 10.0, is_crit)
	hit.element = kind
	return hit


func _apply(hit: AbilityHit) -> void:
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2000.0, 2000.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


func test_a_hit_on_a_weakness_deals_more_and_shows_the_weakness() -> void:
	var enemy := _spawn(ElementResistances.create(-25.0, 25.0, 0.0))

	_apply(_hit(enemy, Element.Kind.FIRE))

	assert_almost_eq(_numbers.amounts[0], 12.5, TOLERANCE)
	assert_eq(_numbers.kinds[0], DamageNumberKind.Kind.DUNGEON_WEAK)
	assert_almost_eq(enemy.hp, 10000.0 - 12.5, TOLERANCE)
	assert_almost_eq(_run.get_damage_dealt(), 12.5, TOLERANCE)


func test_a_hit_on_a_resistance_deals_less_and_shows_the_resistance() -> void:
	var enemy := _spawn(ElementResistances.create(-25.0, 25.0, 0.0))

	_apply(_hit(enemy, Element.Kind.FROST))
	_apply(_hit(enemy, Element.Kind.FROST, true))

	assert_almost_eq(_numbers.amounts[0], 7.5, TOLERANCE)
	assert_eq(_numbers.kinds[0], DamageNumberKind.Kind.DUNGEON_RESISTED)
	assert_eq(_numbers.kinds[1], DamageNumberKind.Kind.DUNGEON_RESISTED_CRIT)


func test_a_neutral_element_and_a_hit_without_element_deal_full_damage() -> void:
	var enemy := _spawn(ElementResistances.create(-25.0, 25.0, 0.0))

	# Der Krit zuerst: Nach dem Blitz-Treffer wäre der Gegner geschockt (Etappe 4).
	_apply(_hit(enemy, Element.Kind.NONE, true))
	_apply(_hit(enemy, Element.Kind.LIGHTNING))

	assert_eq(_numbers.amounts, [10.0, 10.0] as Array[float])
	assert_eq(
		_numbers.kinds,
		(
			[DamageNumberKind.Kind.DUNGEON_CRIT, DamageNumberKind.Kind.DUNGEON_NORMAL]
			as Array[DamageNumberKind.Kind]
		)
	)


func test_an_enemy_without_resistances_takes_full_damage() -> void:
	var enemy := _spawn(null)

	_apply(_hit(enemy, Element.Kind.FIRE))

	assert_eq(_numbers.amounts, [10.0] as Array[float])


func test_a_burn_tick_gets_no_second_element_factor() -> void:
	var enemy := _spawn(ElementResistances.create(-25.0, 0.0, 0.0))
	var status := StatusParams.create_burn(3000.0, 15.0, 500.0, 0.1, Color.WHITE)
	enemy.conditions.burn.ignite(status, 100.0, AbilityHit.SOURCE_FIREBALL)
	var step := _horde.update(
		1000.0,
		CircleHitbox.create(Vector2(2500.0, 1500.0), 10.0),
		DungeonConfigFixture.build_config(),
		_rng
	)
	assert_gt(step.burn_hits.size(), 0, "der Brand tickt")
	var tick_amount := step.burn_hits[0].amount

	_apply(step.burn_hits[0])

	assert_almost_eq(_numbers.amounts[0], tick_amount, TOLERANCE)
	assert_eq(_numbers.kinds[0], DamageNumberKind.Kind.DUNGEON_BURN)


func test_a_puddle_tick_gets_the_element_factor() -> void:
	var enemy := _spawn(ElementResistances.create(-25.0, 0.0, 0.0))
	var puddle_tick := _hit(enemy, Element.Kind.FIRE)
	puddle_tick.is_burn = true

	_apply(puddle_tick)

	assert_almost_eq(_numbers.amounts[0], 12.5, TOLERANCE)
	assert_eq(_numbers.kinds[0], DamageNumberKind.Kind.DUNGEON_BURN, "Takte zeigen kein Zeichen")

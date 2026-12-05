extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7): Die Schadenszahlen eines Treffers kennen sein
# Element und ob er ein Krit auf einen geschockten Gegner war. Takte (Brand, Feuerpfützen,
# Aschefelder) eines Gegners erscheinen zusammengefasst, eine Zahl je Intervall; der Schaden selbst
# bleibt je Takt.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const NUMBER_CONFIG_PATH: String = "res://src/config/damage_number_config.tres"
const ENEMY_HP: float = 10000.0
const TOLERANCE: float = 0.0001


class RecordingNumbers:
	extends HitNumberDisplay
	var amounts: Array[float] = []
	var kinds: Array[DamageNumberKind.Kind] = []
	var elements: Array[Element.Kind] = []
	var shock_crits: Array[bool] = []

	func show_number(_number_position: Vector2, amount: float, kind: DamageNumberKind.Kind) -> void:
		amounts.append(amount)
		kinds.append(kind)
		elements.append(Element.Kind.NONE)
		shock_crits.append(false)

	func show_hit_number(
		_number_position: Vector2,
		amount: float,
		kind: DamageNumberKind.Kind,
		element: Element.Kind,
		is_shock_crit: bool
	) -> void:
		amounts.append(amount)
		kinds.append(kind)
		elements.append(element)
		shock_crits.append(is_shock_crit)


var _content: DungeonContent
var _number_config: DamageNumberConfig
var _horde: EnemyHorde
var _numbers: RecordingNumbers
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent
	_number_config = load(NUMBER_CONFIG_PATH) as DamageNumberConfig


func before_each() -> void:
	_horde = EnemyHorde.new()
	_numbers = RecordingNumbers.new()
	_numbers.tick_batcher = TickNumberBatcher.create(
		_number_config.tick_number_interval_ms, _number_config.get_smallest_shown_amount()
	)
	_applier = DungeonHitApplier.create(_horde, _numbers, LifestealBudget.new(), _content)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_run.start()
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _spawn() -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	var enemy := _horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng)
	enemy.has_entered_world = true
	return enemy


func _apply(hit: AbilityHit) -> void:
	var hits: Array[AbilityHit] = [hit]
	_applier.apply(hits, Vector2.ZERO, AbilityCharacterStats.new(), _unlocked, _run)


func _hit(
	enemy: DungeonEnemy, amount: float, element: Element.Kind, is_crit := false
) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount, is_crit)
	hit.element = element
	return hit


func _burn_tick(enemy: DungeonEnemy, amount: float) -> AbilityHit:
	var hit := _hit(enemy, amount, Element.Kind.FIRE)
	hit.is_burn = true
	hit.has_element_factor = true
	return hit


func test_a_hit_number_carries_its_element() -> void:
	var enemy := _spawn()
	_apply(_hit(enemy, 10.0, Element.Kind.FROST))

	assert_eq(_numbers.elements, [Element.Kind.FROST] as Array[Element.Kind])
	assert_eq(_numbers.shock_crits, [false] as Array[bool])


func test_a_crit_on_a_shocked_enemy_is_marked_but_not_the_hit_that_shocks() -> void:
	var enemy := _spawn()
	_apply(_hit(enemy, 10.0, Element.Kind.LIGHTNING, true))
	_apply(_hit(enemy, 10.0, Element.Kind.FIRE, true))
	_apply(_hit(enemy, 10.0, Element.Kind.FIRE, false))

	assert_eq(_numbers.shock_crits, [false, true, false] as Array[bool])


# Etappe 7a: Der Gegner zählt die Krits auf ihn im Schock, damit die Ansicht den Blitzeinschlag
# zeigt.
func test_a_crit_on_a_shocked_enemy_is_counted_at_the_enemy() -> void:
	var enemy := _spawn()
	_apply(_hit(enemy, 10.0, Element.Kind.LIGHTNING, true))
	_apply(_hit(enemy, 10.0, Element.Kind.FIRE, true))
	_apply(_hit(enemy, 10.0, Element.Kind.FIRE, false))

	assert_eq(enemy.conditions.shock.crits_taken, 1)


func test_burn_ticks_of_one_enemy_come_as_one_number_per_interval() -> void:
	var enemy := _spawn()
	var interval := _number_config.tick_number_interval_ms
	var tick_ms := 500.0
	var ticks := int(2.0 * interval / tick_ms)
	var dealt := 0.0
	for tick in ticks:
		_apply(_burn_tick(enemy, 0.4))
		dealt += 0.4
		_run.advance_time(tick_ms)
	_apply(_burn_tick(enemy, 0.4))
	dealt += 0.4
	_run.advance_time(interval)
	_apply(_hit(enemy, 0.0, Element.Kind.NONE))

	var shown := 0.0
	for amount in _numbers.amounts:
		shown += amount
	assert_eq(_numbers.amounts.size(), 2, "zwei Zahlen statt fünf (eine je Sekunde)")
	for kind in _numbers.kinds:
		assert_eq(kind, DamageNumberKind.Kind.DUNGEON_BURN)
	assert_almost_eq(shown, dealt, TOLERANCE, "zusammen so viel wie alle Takte")
	assert_almost_eq(ENEMY_HP - enemy.hp, dealt, TOLERANCE, "der Schaden kommt je Takt an")


func test_burn_ticks_that_round_to_zero_show_no_number() -> void:
	var enemy := _spawn()
	_apply(_burn_tick(enemy, _number_config.get_smallest_shown_amount() / 3.0))
	_run.advance_time(_number_config.tick_number_interval_ms)
	_apply(_hit(enemy, 0.0, Element.Kind.NONE))

	assert_eq(_numbers.amounts.size(), 0)
	assert_lt(enemy.hp, ENEMY_HP, "Schaden kommt trotzdem an")

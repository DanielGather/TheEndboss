extends GutTest

# Neu (PRD Elemente und Zustände 6.3 und 6.4, Etappe 4): Frost- und Blitz-Treffer legen ihre
# Zustände über `DungeonHitApplier.apply` auf (noch ohne Quelle im Spiel, hier über gebaute
# Treffer). Kälte rechnet mit dem Schaden nach allen Faktoren und dem Leben des Gegners; mit
# Gegenwind gilt die stärkere Verlangsamung; ein eingefrorener Gegner bewegt sich nicht und greift
# nicht an. Kritische Treffer auf einen geschockten Gegner machen mehr Schaden, ein Treffer ohne
# Krit nicht, der auflegende Treffer selbst noch nicht.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ENEMY_HP: float = 10000.0
const WORLD: Vector2 = Vector2(3000.0, 1688.0)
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


func _spawn(position: Vector2 = Vector2(500.0, 500.0), frost_percent: float = 0.0) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, frost_percent, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(
	enemy: DungeonEnemy, kind: Element.Kind, amount: float = 100.0, is_crit: bool = false
) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount, is_crit)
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


## Die Kälte aus diesem Frostschaden an einem Gegner mit `ENEMY_HP` Leben, aus der Config.
func _cold_of(damage: float) -> float:
	return damage / ENEMY_HP * _content.status_effects.chill_buildup_factor


## Frostschaden, der die Kälte des Gegners genau füllt.
func _freezing_damage() -> float:
	return EnemyChill.MAX_CHILL / _content.status_effects.chill_buildup_factor * ENEMY_HP


func _shock_factor() -> float:
	return 1.0 + _content.status_effects.shock_crit_damage_bonus_percent / 100.0


# Kälte und Einfrieren


func test_a_frost_hit_chills_by_the_damage_after_the_element_factor() -> void:
	var plain := _spawn()
	var resistant := _spawn(Vector2(900.0, 500.0), 25.0)

	_apply(_hit(plain, Element.Kind.FROST))
	_apply(_hit(resistant, Element.Kind.FROST))

	assert_almost_eq(plain.conditions.chill.chill, _cold_of(100.0), TOLERANCE)
	assert_almost_eq(resistant.conditions.chill.chill, _cold_of(75.0), TOLERANCE)


func test_other_elements_and_ticks_set_no_cold() -> void:
	var enemy := _spawn()
	var tick := _hit(enemy, Element.Kind.FROST)
	tick.is_burn = true

	_apply(_hit(enemy, Element.Kind.FIRE))
	_apply(_hit(enemy, Element.Kind.LIGHTNING))
	_apply(_hit(enemy, Element.Kind.NONE))
	_apply(tick)

	assert_eq(enemy.conditions.chill.chill, 0.0)


func test_an_elite_freezes_only_half_as_long() -> void:
	var normal := _spawn()
	var elite := _spawn(Vector2(900.0, 500.0))
	elite.make_elite(EliteInfo.create([] as Array[AffixDef], _content.elite, 1.0))

	_apply(_hit(normal, Element.Kind.FROST, _freezing_damage()))
	_apply(_hit(elite, Element.Kind.FROST, _freezing_damage()))

	var rules := _content.status_effects
	assert_almost_eq(normal.conditions.chill.freeze_remaining_ms, rules.freeze_duration_ms, 0.001)
	assert_almost_eq(
		elite.conditions.chill.freeze_remaining_ms,
		rules.freeze_duration_ms * rules.freeze_elite_duration_factor,
		0.001
	)


func test_the_stronger_slow_wins_against_headwind() -> void:
	var player := Vector2(1500.0, 500.0)
	var fresh := _spawn()
	var headwind_only := _spawn()
	var cold_and_headwind := _spawn()
	var effects: Array[AbilityUpgradeEffect] = [HeadwindEffect.new()]
	var talents := AbilityEffectTally.from_effects(effects).fireball_talents
	headwind_only.marks.on_pushed(talents)
	cold_and_headwind.marks.on_pushed(talents)
	# Kälte 90 macht 36 % langsamer, mehr als die 30 % des Gegenwinds.
	var cold_damage := 90.0 / _content.status_effects.chill_buildup_factor * ENEMY_HP
	_apply(_hit(cold_and_headwind, Element.Kind.FROST, cold_damage))

	for enemy: DungeonEnemy in [fresh, headwind_only, cold_and_headwind]:
		enemy.move(100.0, player, WORLD, 0.0)

	var full_step := fresh.position.x - 500.0
	var cold_slow := 90.0 / 100.0 * _content.status_effects.chill_max_slow_percent
	assert_almost_eq(headwind_only.position.x - 500.0, full_step * 0.7, 0.001)
	assert_almost_eq(
		cold_and_headwind.position.x - 500.0,
		full_step * (1.0 - cold_slow / 100.0),
		0.001,
		"die stärkere gilt, sie multiplizieren sich nicht"
	)


func test_a_frozen_enemy_neither_moves_nor_attacks() -> void:
	var config := DungeonConfigFixture.build_config()
	var player := CircleHitbox.create(Vector2(500.0, 500.0), 20.0)
	var frozen := _spawn(Vector2(500.0, 500.0))
	_apply(_hit(frozen, Element.Kind.FROST, _freezing_damage()))
	var frozen_damage := 0.0
	var elapsed_ms := 0.0
	while elapsed_ms < _content.status_effects.freeze_duration_ms - 100.0:
		frozen_damage += _horde.update(100.0, player, config, _rng).damage_to_player
		assert_eq(frozen.position, Vector2(500.0, 500.0), "bleibt stehen")
		elapsed_ms += 100.0
	assert_eq(frozen_damage, 0.0, "greift nicht an")

	var thawed_damage := 0.0
	for _step in 20:
		thawed_damage += _horde.update(100.0, player, config, _rng).damage_to_player
	assert_gt(thawed_damage, 0.0, "aufgetaut greift er wieder an")


# Schock


func test_a_crit_on_a_shocked_enemy_deals_more_but_the_shocking_hit_does_not() -> void:
	var enemy := _spawn()

	_apply(_hit(enemy, Element.Kind.LIGHTNING, 10.0, true))
	_apply(_hit(enemy, Element.Kind.FIRE, 10.0, true))
	_apply(_hit(enemy, Element.Kind.NONE, 10.0, true))
	_apply(_hit(enemy, Element.Kind.FIRE, 10.0))

	assert_almost_eq(_numbers.amounts[0], 10.0, TOLERANCE, "der auflegende Treffer noch nicht")
	assert_almost_eq(_numbers.amounts[1], 10.0 * _shock_factor(), TOLERANCE, "Krit jedes Elements")
	assert_almost_eq(_numbers.amounts[2], 10.0 * _shock_factor(), TOLERANCE)
	assert_almost_eq(_numbers.amounts[3], 10.0, TOLERANCE, "ein Treffer ohne Krit nicht")
	assert_eq(_content.status_effects.shock_crit_damage_bonus_percent, 25.0, "PRD: 25 %")


func test_a_shocked_crit_keeps_the_kind_of_its_element() -> void:
	var enemy := _spawn()

	_apply(_hit(enemy, Element.Kind.LIGHTNING, 10.0))
	_apply(_hit(enemy, Element.Kind.FIRE, 10.0, true))

	assert_eq(_numbers.kinds[1], DamageNumberKind.Kind.DUNGEON_CRIT, "kein Zeichen für Schwäche")


func test_the_shock_wears_off_and_a_new_hit_refreshes_it() -> void:
	var enemy := _spawn()
	var duration := _content.status_effects.shock_duration_ms
	_apply(_hit(enemy, Element.Kind.LIGHTNING, 10.0))
	enemy.advance_conditions(duration - 1.0)
	_apply(_hit(enemy, Element.Kind.LIGHTNING, 10.0))
	enemy.advance_conditions(duration - 1.0)
	assert_true(enemy.conditions.shock.is_shocked(), "aufgefrischt")

	enemy.advance_conditions(1.0)
	_apply(_hit(enemy, Element.Kind.FIRE, 10.0, true))

	assert_false(enemy.conditions.shock.is_shocked())
	assert_almost_eq(_numbers.amounts[2], 10.0, TOLERANCE, "nach dem Schock kein Zuschlag")


func test_the_condition_tints_follow_the_order_of_the_prd() -> void:
	var rules := _content.status_effects
	var enemy := _spawn()
	_apply(_hit(enemy, Element.Kind.FROST, 100.0))
	assert_eq(enemy.get_condition_tint(), rules.chill_tint, "unterkühlt")
	_apply(_hit(enemy, Element.Kind.LIGHTNING, 10.0))
	assert_eq(enemy.get_condition_tint(), rules.shock_tint, "Schock vor unterkühlt")
	_apply(_hit(enemy, Element.Kind.FIRE, 10.0))
	assert_eq(enemy.get_condition_tint(), rules.burn_tint, "Brand vor Schock")
	_apply(_hit(enemy, Element.Kind.FROST, _freezing_damage()))
	assert_eq(enemy.get_condition_tint(), rules.freeze_tint, "eingefroren vor allem")

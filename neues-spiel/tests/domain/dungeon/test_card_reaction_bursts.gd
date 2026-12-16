extends GutTest

# Neu (Bild der Reaktionen Splittertod und Thermoschock, PRD Karten, Builds und Entwicklungen 8.1
# und 8.2): `CardElementEffects` merkt sich je Auslösung einen `CardReactionBurst` mit dem Ort des
# Auslösers, dem Umkreis der Karte und den Orten der Ziele; `take_bursts` gibt sie einmal heraus.
# Ohne Auslösung gibt es keinen, und ohne Abholen wächst die Liste nicht über
# `MAX_PENDING_BURSTS`. Werte der Karten aus der echten Config.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const CENTER: Vector2 = Vector2(500.0, 500.0)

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
	_rng.seed = 11


func _card(option_id: String) -> CardElementEffect:
	return _content.abilities.get_upgrade(option_id).effect as CardElementEffect


func _configure(option_id: String) -> void:
	var effects: Array[AbilityUpgradeEffect] = [_card(option_id)]
	_applier.element_effects.configure(AbilityEffectTally.from_effects(effects).card_element_rules)


func _spawn(position: Vector2, hp: float = 10000.0) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = hp
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, amount: float, kind: Element.Kind) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = kind
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	return hit


func _apply(hits: Array[AbilityHit]) -> void:
	_applier.apply(
		hits,
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


func _freeze(enemy: DungeonEnemy) -> void:
	var status := StatusParams.create_chill(_content.status_effects, 1.0)
	enemy.conditions.chill.freeze_now(status, false)


func test_shatter_death_notes_one_burst_with_its_targets() -> void:
	var card := _card("shatter_death")
	_configure("shatter_death")
	var frozen := _spawn(CENTER, 100.0)
	var near := _spawn(CENTER + Vector2(60.0, 0.0))
	_freeze(frozen)

	_apply([_hit(frozen, 2000.0, Element.Kind.NONE)] as Array[AbilityHit])
	var bursts := _applier.element_effects.take_bursts()

	assert_eq(bursts.size(), 1)
	assert_eq(bursts[0].kind, CardReactionBurst.Kind.SHATTER_DEATH)
	assert_eq(bursts[0].center, CENTER)
	assert_eq(bursts[0].radius_px, card.radius_px)
	assert_eq(bursts[0].target_positions, PackedVector2Array([near.position]))
	assert_eq(_applier.element_effects.take_bursts().size(), 0, "einmal abgeholt, dann leer")


func test_shatter_death_has_at_most_count_targets() -> void:
	var card := _card("shatter_death")
	_configure("shatter_death")
	var frozen := _spawn(CENTER, 100.0)
	for index in card.count + 2:
		_spawn(CENTER + Vector2.from_angle(TAU * index / (card.count + 2)) * 50.0)
	_freeze(frozen)

	_apply([_hit(frozen, 2000.0, Element.Kind.NONE)] as Array[AbilityHit])

	assert_eq(_applier.element_effects.take_bursts()[0].target_positions.size(), card.count)


func test_a_death_without_ice_or_a_survivor_notes_nothing() -> void:
	_configure("shatter_death")
	var warm := _spawn(CENTER, 100.0)
	var survivor := _spawn(CENTER + Vector2(1000.0, 0.0), 100000.0)
	_spawn(CENTER + Vector2(60.0, 0.0))
	_freeze(survivor)

	_apply([_hit(warm, 2000.0, Element.Kind.NONE)] as Array[AbilityHit])
	_apply([_hit(survivor, 10.0, Element.Kind.NONE)] as Array[AbilityHit])

	assert_eq(_applier.element_effects.take_bursts().size(), 0)


func test_thermal_shock_notes_the_struck_enemy_and_its_area() -> void:
	var card := _card("thermal_shock")
	_configure("thermal_shock")
	var frozen := _spawn(CENTER)
	var near := _spawn(CENTER + Vector2(60.0, 0.0))
	_spawn(CENTER + Vector2(card.radius_px + 80.0, 0.0))
	_freeze(frozen)

	_apply([_hit(frozen, 100.0, Element.Kind.FIRE)] as Array[AbilityHit])
	var bursts := _applier.element_effects.take_bursts()

	assert_eq(bursts.size(), 1)
	assert_eq(bursts[0].kind, CardReactionBurst.Kind.THERMAL_SHOCK)
	assert_eq(bursts[0].center, CENTER)
	assert_eq(bursts[0].radius_px, card.radius_px)
	assert_eq(
		bursts[0].target_positions,
		PackedVector2Array([frozen.position, near.position]),
		"er selbst und wer in der Fläche steht"
	)


func test_a_fire_strike_on_a_warm_enemy_notes_nothing() -> void:
	_configure("thermal_shock")
	var warm := _spawn(CENTER)

	_apply([_hit(warm, 100.0, Element.Kind.FIRE)] as Array[AbilityHit])

	assert_eq(_applier.element_effects.take_bursts().size(), 0)


func test_unfetched_bursts_are_capped() -> void:
	_configure("thermal_shock")
	var strikes: Array[AbilityHit] = []
	for index in CardElementEffects.MAX_PENDING_BURSTS + 5:
		var frozen := _spawn(Vector2(index * 400.0, 500.0))
		_freeze(frozen)
		strikes.append(_hit(frozen, 1.0, Element.Kind.FIRE))

	_apply(strikes)

	assert_eq(_applier.element_effects.take_bursts().size(), CardElementEffects.MAX_PENDING_BURSTS)

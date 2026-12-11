extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 5.3 und 8.1, Etappe B3): die Frost-Karten am Treffer.
# Klirrende Kälte und Tiefschlaf verstärken Kälte und Einfrieren, Splittertod schickt beim Tod
# eines Eingefrorenen Scherben (die sich nicht selbst wieder auslösen), Frostbiss und Sprödbruch
# wirken gegen Eingefrorene. Werte der Karten aus der echten Config.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"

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


func _effect(option_id: String) -> AbilityUpgradeEffect:
	return _content.abilities.get_upgrade(option_id).effect


func _tally(option_ids: Array[String]) -> AbilityEffectTally:
	var effects: Array[AbilityUpgradeEffect] = []
	for option_id in option_ids:
		effects.append(_effect(option_id))
	return AbilityEffectTally.from_effects(effects)


func _spawn(position: Vector2, hp: float = 10000.0) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = hp
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, amount: float, kind: Element.Kind) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = kind
	hit.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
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


func test_the_new_frost_cards_count_as_frost() -> void:
	for option_id: String in ["biting_cold", "deep_sleep", "shatter_death"]:
		assert_eq((_effect(option_id) as CardElementEffect).get_element(), Element.Kind.FROST)
	for option_id: String in [
		"biting_cold", "deep_sleep", "shatter_death", "frostbite", "brittle_break", "frost_power"
	]:
		assert_eq(_content.abilities.get_upgrade(option_id).required_tags, AbilityTag.Tag.FROST)


func test_biting_cold_and_deep_sleep_strengthen_chill_and_freeze_only() -> void:
	var cold := _effect("biting_cold") as CardElementEffect
	var sleep := _effect("deep_sleep") as CardElementEffect
	var effects := CardElementEffects.create(_horde)
	effects.configure(
		_tally(["biting_cold", "biting_cold", "deep_sleep"] as Array[String]).card_element_rules
	)
	var chill := StatusParams.create_chill(_content.status_effects, 2.0)
	var burn := StatusParams.create_burn(1000.0, 10.0, 250.0, 0.1, Color.WHITE)

	effects.boost_status(chill)
	effects.boost_status(burn)

	assert_almost_eq(chill.chill_buildup_factor, 2.0 * (1.0 + 2.0 * cold.amount / 100.0), 0.0001)
	assert_almost_eq(chill.freeze_bonus_ms, sleep.amount, 0.001)
	assert_eq(burn.chill_buildup_factor, 0.0)


func test_deep_sleep_keeps_a_frozen_enemy_longer_frozen() -> void:
	var sleep := _effect("deep_sleep") as CardElementEffect
	var effects := CardElementEffects.create(_horde)
	effects.configure(_tally(["deep_sleep"] as Array[String]).card_element_rules)
	var plain := _spawn(Vector2(500.0, 500.0))
	var longer := _spawn(Vector2(900.0, 500.0))
	var plain_status := StatusParams.create_chill(_content.status_effects, 1.0)
	var longer_status := StatusParams.create_chill(_content.status_effects, 1.0)
	effects.boost_status(longer_status)

	plain.conditions.chill.freeze_now(plain_status, false)
	longer.conditions.chill.freeze_now(longer_status, false)

	assert_almost_eq(
		longer.conditions.chill.freeze_remaining_ms - plain.conditions.chill.freeze_remaining_ms,
		sleep.amount,
		0.01
	)


func test_shatter_death_strikes_its_count_of_neighbours_once() -> void:
	var card := _effect("shatter_death") as CardElementEffect
	_applier.element_effects.configure(
		_tally(["shatter_death"] as Array[String]).card_element_rules
	)
	var frozen := _spawn(Vector2(500.0, 500.0), 1000.0)
	var near: Array[DungeonEnemy] = []
	for offset: Vector2 in [Vector2(60, 0), Vector2(-60, 0), Vector2(0, 60), Vector2(0, -60)]:
		near.append(_spawn(Vector2(500.0, 500.0) + offset))
	var far := _spawn(Vector2(900.0, 500.0))
	_freeze(frozen)

	_apply([_hit(frozen, 2000.0, Element.Kind.NONE)] as Array[AbilityHit])

	assert_true(frozen.is_dying())
	var struck := near.filter(func(enemy: DungeonEnemy) -> bool: return enemy.hp < 10000.0)
	assert_eq(struck.size(), card.count)
	assert_eq(far.hp, 10000.0)


func test_shatter_death_needs_a_frozen_enemy() -> void:
	_applier.element_effects.configure(
		_tally(["shatter_death"] as Array[String]).card_element_rules
	)
	var dying := _spawn(Vector2(500.0, 500.0), 100.0)
	var near := _spawn(Vector2(560.0, 500.0))

	_apply([_hit(dying, 2000.0, Element.Kind.NONE)] as Array[AbilityHit])

	assert_true(dying.is_dying())
	assert_eq(near.hp, 10000.0)


func test_shatter_death_needs_a_death_and_does_not_chain() -> void:
	_applier.element_effects.configure(
		_tally(["shatter_death"] as Array[String]).card_element_rules
	)
	var survivor := _spawn(Vector2(500.0, 500.0), 100000.0)
	var watcher := _spawn(Vector2(560.0, 500.0))
	_freeze(survivor)
	_apply([_hit(survivor, 10.0, Element.Kind.NONE)] as Array[AbilityHit])
	assert_eq(watcher.hp, 10000.0, "kein Tod, keine Scherben")

	var frozen := _spawn(Vector2(1500.0, 500.0), 100.0)
	var fragile := _spawn(Vector2(1560.0, 500.0), 10.0)
	var behind := _spawn(Vector2(1600.0, 500.0))
	_freeze(frozen)
	_freeze(fragile)
	_apply([_hit(frozen, 2000.0, Element.Kind.NONE)] as Array[AbilityHit])

	assert_true(fragile.is_dying(), "die Scherben töten den eingefrorenen Nachbarn")
	assert_almost_eq(
		behind.hp, 10000.0 - 2000.0 * 0.4, 1.0, "nur die erste Salve trifft ihn, keine zweite"
	)


func test_frostbite_and_brittle_break_work_against_frozen_enemies_only() -> void:
	var bite := _effect("frostbite") as CardHitRuleEffect
	var brittle := _effect("brittle_break") as CardHitRuleEffect
	var effects := CardHitEffects.create(_rng)
	var stats := CardHitStats.new()
	stats.crit_damage = 2.0
	stats.allows_crit = true
	effects.configure(
		_tally(["frostbite", "brittle_break"] as Array[String]).card_hit_rules,
		{} as Dictionary[StringName, CardHitStats],
		stats
	)
	var frozen := _spawn(Vector2(500.0, 500.0))
	var warm := _spawn(Vector2(900.0, 500.0))
	_freeze(frozen)
	var crit := _hit(frozen, 10.0, Element.Kind.NONE)
	crit.is_crit = true

	assert_almost_eq(effects.get_damage_factor(crit, frozen), 1.0 + bite.amount / 100.0, 0.0001)
	assert_eq(effects.get_damage_factor(_hit(warm, 10.0, Element.Kind.NONE), warm), 1.0)
	assert_almost_eq(
		effects.get_crit_damage_factor(crit, frozen), (2.0 + brittle.amount / 100.0) / 2.0, 0.0001
	)
	assert_eq(effects.get_crit_damage_factor(_hit(frozen, 10.0, Element.Kind.NONE), frozen), 1.0)
	var warm_crit := _hit(warm, 10.0, Element.Kind.NONE)
	warm_crit.is_crit = true
	assert_eq(effects.get_crit_damage_factor(warm_crit, warm), 1.0)


func test_frost_power_raises_only_frost_abilities() -> void:
	var power := _effect("frost_power")
	var lance := _content.abilities.frost_lance
	var ball := _content.abilities.fireball
	assert_eq(
		(
			AbilityStats
			. filter_by_tags([power] as Array[AbilityUpgradeEffect], lance.traits.tags)
			. size()
		),
		1
	)
	assert_eq(
		(
			AbilityStats
			. filter_by_tags([power] as Array[AbilityUpgradeEffect], ball.traits.tags)
			. size()
		),
		0
	)

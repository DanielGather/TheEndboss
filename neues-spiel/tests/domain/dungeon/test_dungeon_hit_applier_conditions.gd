extends GutTest

# Neu (PRD Elemente und Zustände 6.1 und 6.2, Etappe 3): Jeder Feuer-Treffer, der Schaden macht und
# den Gegner leben lässt, legt den Brand auf (Grundwert der `StatusEffectConfig`, aus dem Schaden
# nach allen Faktoren). Das Feuerball-Talent "Brand" verstärkt nur den Brand des Feuerballs.
# Takte (`is_burn`), Treffer ohne Element und andere Elemente legen keinen Brand auf. Lauffeuer
# springt nur beim Brand eines Feuerballs, und am Nachbarn gilt dessen Feuer-Resistenz.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TOLERANCE: float = 0.0001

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


func _spawn(position: Vector2, fire_percent: float = 0.0) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 10000.0
	enemy_def.resistances = ElementResistances.create(fire_percent, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, kind: Element.Kind, source_id: StringName) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), 100.0)
	hit.element = kind
	hit.source_ability_id = source_id
	return hit


func _apply(hit: AbilityHit) -> void:
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


## Schaden je Takt bei diesem Anteil pro Sekunde und diesem Treffer, aus der Config.
func _tick(percent: float, hit_damage: float) -> float:
	return hit_damage * percent / 100.0 * _content.status_effects.burn_tick_ms / 1000.0


func _fireball_talents(effects: Array[AbilityUpgradeEffect]) -> FireballTalents:
	return AbilityEffectTally.from_effects(effects).fireball_talents


func test_a_fire_wave_sets_the_base_burn() -> void:
	var enemy := _spawn(Vector2(500.0, 500.0))

	_apply(_hit(enemy, Element.Kind.FIRE, &"firewave"))

	var burn := enemy.conditions.burn
	var config := _content.status_effects
	assert_true(burn.is_burning())
	assert_eq(burn.remaining_ms, config.burn_duration_ms)
	assert_almost_eq(
		burn.damage_per_tick, _tick(config.burn_base_damage_per_s_percent, 100.0), TOLERANCE
	)
	assert_eq(burn.source_ability_id, &"firewave")
	assert_eq(burn.lifesteal_coefficient, config.burn_lifesteal_coefficient)


func test_the_burn_counts_the_damage_after_the_element_factor() -> void:
	var enemy := _spawn(Vector2(500.0, 500.0), 25.0)

	_apply(_hit(enemy, Element.Kind.FIRE, &"firewave"))

	var percent := _content.status_effects.burn_base_damage_per_s_percent
	assert_almost_eq(enemy.conditions.burn.damage_per_tick, _tick(percent, 75.0), TOLERANCE)


func test_a_fireball_with_the_burn_talent_reaches_fifteen_percent() -> void:
	var enemy := _spawn(Vector2(500.0, 500.0))
	var hit := _hit(enemy, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)
	hit.talents = _fireball_talents([BurnEffect.new()] as Array[AbilityUpgradeEffect])

	_apply(hit)

	assert_almost_eq(enemy.conditions.burn.damage_per_tick, _tick(15.0, 100.0), TOLERANCE)


func test_the_stronger_burn_wins_whatever_comes_first() -> void:
	var first := _spawn(Vector2(500.0, 500.0))
	var second := _spawn(Vector2(900.0, 500.0))
	var talents := _fireball_talents([BurnEffect.new()] as Array[AbilityUpgradeEffect])
	var fireball_first := _hit(first, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)
	fireball_first.talents = talents
	var fireball_second := _hit(second, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)
	fireball_second.talents = talents

	_apply(fireball_first)
	_apply(_hit(first, Element.Kind.FIRE, &"firewave"))
	_apply(_hit(second, Element.Kind.FIRE, &"firewave"))
	_apply(fireball_second)

	for enemy in [first, second] as Array[DungeonEnemy]:
		assert_almost_eq(enemy.conditions.burn.damage_per_tick, _tick(15.0, 100.0), TOLERANCE)
		assert_eq(enemy.conditions.burn.source_ability_id, AbilityHit.SOURCE_FIREBALL)


func test_other_elements_ticks_and_hits_without_element_set_no_burn() -> void:
	var enemy := _spawn(Vector2(500.0, 500.0))
	var puddle_tick := _hit(enemy, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)
	puddle_tick.is_burn = true

	_apply(_hit(enemy, Element.Kind.FROST, &"x"))
	_apply(_hit(enemy, Element.Kind.LIGHTNING, &"x"))
	_apply(_hit(enemy, Element.Kind.NONE, &"x"))
	_apply(puddle_tick)

	assert_false(enemy.conditions.burn.is_burning())


func test_a_frost_fireball_with_the_burn_talent_sets_no_burn() -> void:
	var enemy := _spawn(Vector2(500.0, 500.0))
	var hit := _hit(enemy, Element.Kind.FROST, AbilityHit.SOURCE_FIREBALL)
	hit.talents = _fireball_talents([BurnEffect.new()] as Array[AbilityUpgradeEffect])

	_apply(hit)

	assert_false(enemy.conditions.burn.is_burning())


func test_a_killing_hit_sets_no_burn() -> void:
	var enemy := _spawn(Vector2(500.0, 500.0))
	enemy.hp = 50.0

	_apply(_hit(enemy, Element.Kind.FIRE, &"firewave"))

	assert_true(enemy.is_dying())
	assert_false(enemy.conditions.burn.is_burning())


func test_only_the_burn_of_a_fireball_with_spreading_fire_jumps() -> void:
	var by_wave := _spawn(Vector2(500.0, 500.0))
	var by_fireball := _spawn(Vector2(1500.0, 500.0))
	var near_wave := _spawn(Vector2(540.0, 500.0))
	var near_fireball := _spawn(Vector2(1540.0, 500.0))
	_apply(_hit(by_wave, Element.Kind.FIRE, &"firewave"))
	var fireball := _hit(by_fireball, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)
	fireball.talents = _fireball_talents(
		[BurnEffect.new(), SpreadingFireEffect.new()] as Array[AbilityUpgradeEffect]
	)
	_apply(fireball)

	_horde.apply_damage(by_wave.id, 999999.0, &"firewave")
	_horde.apply_damage(by_fireball.id, 999999.0, AbilityHit.SOURCE_FIREBALL)
	_horde._reap_dead()

	assert_false(near_wave.conditions.burn.is_burning(), "der Brand der Feuerwelle springt nicht")
	assert_true(near_fireball.conditions.burn.is_burning(), "der des Feuerballs springt")
	# Etappe 7a: Der Nachbar merkt sich, woher der Brand kam (die Flammenzunge der Ansicht).
	assert_eq(near_fireball.conditions.burn.catch_count, 1)
	assert_eq(near_fireball.conditions.burn.caught_from, Vector2(1500.0, 500.0))


func test_a_jumping_burn_takes_the_fire_resistance_of_its_new_target() -> void:
	var ghoul := _spawn(Vector2(500.0, 500.0), -25.0)
	var cultist := _spawn(Vector2(540.0, 500.0), 25.0)
	var fireball := _hit(ghoul, Element.Kind.FIRE, AbilityHit.SOURCE_FIREBALL)
	fireball.talents = _fireball_talents(
		[BurnEffect.new(), SpreadingFireEffect.new()] as Array[AbilityUpgradeEffect]
	)
	_apply(fireball)
	assert_almost_eq(ghoul.conditions.burn.damage_per_tick, _tick(15.0, 125.0), TOLERANCE)

	_horde.apply_damage(ghoul.id, 999999.0, AbilityHit.SOURCE_FIREBALL)
	_horde._reap_dead()

	assert_almost_eq(
		cultist.conditions.burn.damage_per_tick,
		_tick(15.0, 75.0),
		TOLERANCE,
		"100 Schaden mit Faktor 0,75 statt 1,25"
	)


## Kettenblitz-Talent Breite Front (PRD Talentbäume der Zauber 5, Etappe 4): Ein Treffer mit
## `status_duration_factor` legt seinen Schock so viel länger auf.
func test_a_hit_with_a_status_duration_factor_shocks_longer() -> void:
	var plain := _spawn(Vector2(500.0, 500.0))
	var longer := _spawn(Vector2(900.0, 500.0))
	var long_hit := _hit(longer, Element.Kind.LIGHTNING, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	long_hit.status_duration_factor = 2.0

	_apply(_hit(plain, Element.Kind.LIGHTNING, AbilityHit.SOURCE_CHAIN_LIGHTNING))
	_apply(long_hit)

	var duration := _content.status_effects.shock_duration_ms
	assert_almost_eq(plain.conditions.shock.remaining_ms, duration, TOLERANCE)
	assert_almost_eq(longer.conditions.shock.remaining_ms, duration * 2.0, TOLERANCE)

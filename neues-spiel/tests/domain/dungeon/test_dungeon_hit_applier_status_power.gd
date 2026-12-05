extends GutTest

# Neu (PRD Elemente und Zustände 8.2, Etappe 5): Die Zustandsstärke der Figur verstärkt beim
# Auflegen den Brand-Schaden (Grundwert und Zuschlag des Talents "Brand"), die Kälte je Treffer und
# den Krit-Zuschlag des Schocks. Erwartet aus der `StatusEffectConfig`: Wert mal (1 + 0,5).

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ENEMY_HP: float = 10000.0
const TOLERANCE: float = 0.0001
const STATUS_POWER: float = 0.5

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


func _spawn() -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	var enemy := _horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, kind: Element.Kind, is_crit: bool = false) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), 100.0, is_crit)
	hit.element = kind
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	return hit


func _apply(hit: AbilityHit, status_power: float = STATUS_POWER) -> void:
	var character := AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0)
	character.status_power = status_power
	_applier.apply([hit] as Array[AbilityHit], Vector2(2500.0, 1500.0), character, _unlocked, _run)


## Schaden je Takt bei diesem Anteil pro Sekunde und 100 Schaden, aus der Config.
func _tick(percent: float) -> float:
	return 100.0 * percent / 100.0 * _content.status_effects.burn_tick_ms / 1000.0


func test_the_burn_deals_fifty_percent_more_with_fifty_percent_status_power() -> void:
	var enemy := _spawn()

	_apply(_hit(enemy, Element.Kind.FIRE))

	var percent := _content.status_effects.burn_base_damage_per_s_percent
	assert_almost_eq(enemy.conditions.burn.damage_per_tick, _tick(percent * 1.5), TOLERANCE)


func test_the_burn_talent_is_strengthened_as_well() -> void:
	var enemy := _spawn()
	var hit := _hit(enemy, Element.Kind.FIRE)
	hit.talents = (
		AbilityEffectTally
		. from_effects([BurnEffect.new()] as Array[AbilityUpgradeEffect])
		. fireball_talents
	)

	_apply(hit)

	var config := _content.status_effects
	var percent := (
		config.burn_base_damage_per_s_percent + hit.talents.burn_bonus_damage_per_s_percent
	)
	assert_almost_eq(enemy.conditions.burn.damage_per_tick, _tick(percent * 1.5), TOLERANCE)


func test_frost_hits_build_fifty_percent_more_cold() -> void:
	var enemy := _spawn()

	_apply(_hit(enemy, Element.Kind.FROST))

	var expected := 100.0 / ENEMY_HP * _content.status_effects.chill_buildup_factor * 1.5
	assert_almost_eq(enemy.conditions.chill.chill, expected, TOLERANCE)


func test_the_shock_crit_bonus_grows_with_status_power() -> void:
	var enemy := _spawn()

	_apply(_hit(enemy, Element.Kind.LIGHTNING))

	var bonus := _content.status_effects.shock_crit_damage_bonus_percent * 1.5
	assert_almost_eq(
		enemy.conditions.shock.get_crit_damage_factor(true), 1.0 + bonus / 100.0, TOLERANCE
	)


func test_without_status_power_the_base_values_apply() -> void:
	var enemy := _spawn()

	_apply(_hit(enemy, Element.Kind.FIRE), 0.0)

	var percent := _content.status_effects.burn_base_damage_per_s_percent
	assert_almost_eq(enemy.conditions.burn.damage_per_tick, _tick(percent), TOLERANCE)


func test_ticks_and_hits_without_element_still_set_nothing() -> void:
	var config := _content.status_effects
	var tick := AbilityHit.create("1", 100.0)
	tick.element = Element.Kind.FIRE
	tick.is_burn = true

	assert_null(StatusParams.for_hit(config, tick, STATUS_POWER))
	assert_null(StatusParams.for_hit(config, AbilityHit.create("1", 100.0), STATUS_POWER))

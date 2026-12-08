extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 8.1, Etappe A3): Die Element-Karten für Feuer und Blitz
# am Treffer. Langer Brand und Starkstrom verstärken den Zustand, Flugfeuer lässt den Brand beim
# Tod überspringen, Aschenexplosion und Kurzschluss treffen beim Tod und lösen sich nicht selbst
# wieder aus, Stromfluss gibt einen frischen Schock halb so stark weiter.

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


## Wendet die Treffer an; die Folgetreffer der Karten laufen in derselben Schleife mit.
func _apply(hits: Array[AbilityHit]) -> void:
	_applier.apply(
		hits,
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


func _use(rules: CardElementRules) -> void:
	_applier.element_effects.configure(rules)


func test_long_burn_burns_one_second_longer() -> void:
	var plain := _spawn(Vector2(500.0, 500.0))
	_apply([_hit(plain, 100.0, Element.Kind.FIRE)] as Array[AbilityHit])
	var rules := CardElementRules.new()
	rules.burn_extra_ms = 1000.0
	_use(rules)
	var longer := _spawn(Vector2(900.0, 500.0))
	_apply([_hit(longer, 100.0, Element.Kind.FIRE)] as Array[AbilityHit])

	assert_almost_eq(
		longer.conditions.burn.remaining_ms - plain.conditions.burn.remaining_ms, 1000.0, 0.01
	)


func test_flying_fire_lets_the_burn_jump_when_a_burning_enemy_dies() -> void:
	var rules := CardElementRules.new()
	rules.flying_fire_targets = 2
	rules.flying_fire_radius_px = 100.0
	_use(rules)
	var dying := _spawn(Vector2(500.0, 500.0), 150.0)
	_apply([_hit(dying, 100.0, Element.Kind.FIRE)] as Array[AbilityHit])

	assert_eq(dying.conditions.burn.spread_count, 2)
	assert_eq(dying.conditions.burn.spread_radius_px, 100.0)


func test_ash_explosion_hits_the_neighbours_of_a_burn_death_once() -> void:
	var rules := CardElementRules.new()
	rules.ash_radius_px = 70.0
	rules.ash_percent = 150.0
	rules.ash_tick_count = 10
	_use(rules)
	var dying := _spawn(Vector2(500.0, 500.0), 1000.0)
	var neighbour := _spawn(Vector2(540.0, 500.0))
	_apply([_hit(dying, 100.0, Element.Kind.FIRE)] as Array[AbilityHit])
	var tick := dying.conditions.burn.damage_per_tick
	var hp_before := neighbour.hp
	var burn_tick := _hit(dying, dying.hp + 1.0, Element.Kind.FIRE)
	burn_tick.is_burn = true

	_apply([burn_tick] as Array[AbilityHit])

	assert_almost_eq(hp_before - neighbour.hp, tick * 1.5 * 10.0, 0.01)


func test_ash_explosion_needs_a_death_by_the_burn() -> void:
	var rules := CardElementRules.new()
	rules.ash_radius_px = 70.0
	rules.ash_percent = 150.0
	_use(rules)
	var dying := _spawn(Vector2(500.0, 500.0), 1000.0)
	var neighbour := _spawn(Vector2(540.0, 500.0))
	_apply([_hit(dying, 100.0, Element.Kind.FIRE)] as Array[AbilityHit])
	var hp_before := neighbour.hp

	_apply([_hit(dying, 5000.0, Element.Kind.FIRE)] as Array[AbilityHit])

	assert_eq(neighbour.hp, hp_before, "ein normaler Treffer tötet, nicht der Brand")


func test_high_current_makes_the_shock_stronger() -> void:
	var plain := _spawn(Vector2(500.0, 500.0))
	_apply([_hit(plain, 100.0, Element.Kind.LIGHTNING)] as Array[AbilityHit])
	var rules := CardElementRules.new()
	rules.shock_power_percent = 15.0
	_use(rules)
	var strong := _spawn(Vector2(900.0, 500.0))
	_apply([_hit(strong, 100.0, Element.Kind.LIGHTNING)] as Array[AbilityHit])

	assert_almost_eq(
		strong.conditions.shock.crit_damage_bonus_percent,
		plain.conditions.shock.crit_damage_bonus_percent * 1.15,
		0.001
	)


func test_short_circuit_strikes_two_neighbours_without_a_chain_reaction() -> void:
	var rules := CardElementRules.new()
	rules.short_circuit_targets = 2
	rules.short_circuit_percent = 60.0
	rules.short_circuit_radius_px = 150.0
	_use(rules)
	var shocked := _spawn(Vector2(500.0, 500.0), 1000.0)
	var first := _spawn(Vector2(560.0, 500.0), 50.0)
	var second := _spawn(Vector2(440.0, 500.0), 50.0)
	var far := _spawn(Vector2(900.0, 500.0))
	_apply([_hit(shocked, 10.0, Element.Kind.LIGHTNING)] as Array[AbilityHit])
	_apply([_hit(first, 10.0, Element.Kind.LIGHTNING)] as Array[AbilityHit])
	var far_before := far.hp

	_apply([_hit(shocked, 2000.0, Element.Kind.NONE)] as Array[AbilityHit])

	assert_true(first.is_dying(), "60 % von 2000 töten ihn")
	assert_true(second.is_dying())
	assert_eq(far.hp, far_before, "der Tod des geschockten Ersten löst keinen Kurzschluss aus")


func test_current_flow_passes_half_the_shock_to_the_nearest_enemy() -> void:
	var rules := CardElementRules.new()
	rules.current_flow_targets = 1
	rules.current_flow_radius_px = 80.0
	rules.current_flow_share = 0.5
	_use(rules)
	var struck := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(560.0, 500.0))
	var far := _spawn(Vector2(800.0, 500.0))

	_apply([_hit(struck, 100.0, Element.Kind.LIGHTNING)] as Array[AbilityHit])

	assert_true(near.conditions.shock.is_shocked())
	assert_almost_eq(
		near.conditions.shock.crit_damage_bonus_percent,
		struck.conditions.shock.crit_damage_bonus_percent * 0.5,
		0.001
	)
	assert_false(far.conditions.shock.is_shocked())

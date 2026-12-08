extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 5.3, Etappe A2): Die Bedingungs-Karten am Treffer.
# Schwelbrand und Hinrichtung zählen in den Topf „erhöht“ des Zaubers, Auftakt und Spannungsspitze
# machen Treffer kritisch, Funkenzünder und Lebensfunke verstärken Zustand und Lebensraub.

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
	_rng.seed = 7


func _spawn() -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 10000.0
	var enemy := _horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, kind: Element.Kind = Element.Kind.NONE) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), 100.0)
	hit.element = kind
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	return hit


## Wendet den Treffer an und gibt den Schaden am Gegner zurück.
func _damage_of(hit: AbilityHit, enemy: DungeonEnemy) -> float:
	var hp_before := enemy.hp
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)
	return hp_before - enemy.hp


func _use(rules: CardHitRules, increased_percent: float = 0.0, allows_crit: bool = true) -> void:
	var stats := CardHitStats.new()
	stats.increased_percent = increased_percent
	stats.crit_damage = 2.0
	stats.allows_crit = allows_crit
	_applier.card_effects = CardHitEffects.create(_rng)
	_applier.card_effects.configure(rules, {}, stats)


func test_smolder_adds_to_the_increased_pot_against_burning_enemies() -> void:
	var rules := CardHitRules.new()
	rules.burning_damage_percent = 20.0
	_use(rules, 20.0)
	var enemy := _spawn()
	_damage_of(_hit(enemy, Element.Kind.FIRE), enemy)
	assert_true(enemy.conditions.burn.is_burning())

	# (1 + 0,2 + 0,2) / (1 + 0,2): +20 % im selben Topf, nicht × 1,2.
	assert_almost_eq(_damage_of(_hit(enemy), enemy), 100.0 * 1.4 / 1.2, 0.01)


func test_smolder_does_nothing_without_a_burn() -> void:
	var rules := CardHitRules.new()
	rules.burning_damage_percent = 20.0
	_use(rules, 20.0)
	var enemy := _spawn()

	assert_almost_eq(_damage_of(_hit(enemy), enemy), 100.0, 0.01)


func test_execution_works_below_the_life_threshold() -> void:
	var rules := CardHitRules.new()
	rules.low_life_damage_percent = 30.0
	rules.low_life_threshold = 0.3
	_use(rules)
	var enemy := _spawn()
	assert_almost_eq(_damage_of(_hit(enemy), enemy), 100.0, 0.01, "volles Leben")

	enemy.hp = 2000.0
	assert_almost_eq(_damage_of(_hit(enemy), enemy), 130.0, 0.01)


func test_opening_strike_makes_only_the_first_hit_critical() -> void:
	var rules := CardHitRules.new()
	rules.first_hit_crits = true
	_use(rules)
	var enemy := _spawn()
	var first := _hit(enemy)

	assert_almost_eq(_damage_of(first, enemy), 200.0, 0.01)
	assert_true(first.is_crit)
	assert_almost_eq(_damage_of(_hit(enemy), enemy), 100.0, 0.01)


func test_opening_strike_loses_against_never_crit() -> void:
	var rules := CardHitRules.new()
	rules.first_hit_crits = true
	_use(rules, 0.0, false)
	var enemy := _spawn()
	var first := _hit(enemy)

	assert_almost_eq(_damage_of(first, enemy), 100.0, 0.01)
	assert_false(first.is_crit)


func test_voltage_spike_crits_against_shocked_enemies() -> void:
	var rules := CardHitRules.new()
	rules.shocked_crit_chance = 1.0
	_use(rules)
	var enemy := _spawn()
	var plain := _hit(enemy)
	_damage_of(plain, enemy)
	assert_false(plain.is_crit, "noch nicht geschockt")

	_damage_of(_hit(enemy, Element.Kind.LIGHTNING), enemy)
	assert_true(enemy.conditions.shock.is_shocked())
	var spiked := _hit(enemy)
	_damage_of(spiked, enemy)
	assert_true(spiked.is_crit)


func test_spark_igniter_doubles_the_status_power_of_crits() -> void:
	var rules := CardHitRules.new()
	rules.crit_status_factor = 2.0
	var effects := CardHitEffects.create(_rng)
	effects.configure(rules, {}, CardHitStats.new())
	var crit := AbilityHit.create("1", 100.0)
	crit.is_crit = true

	assert_almost_eq(effects.get_status_power(crit, 0.5), 2.0, 0.0001, "(1 + 0,5) × 2 − 1")
	assert_almost_eq(effects.get_status_power(AbilityHit.create("1", 100.0), 0.5), 0.5, 0.0001)


func test_life_spark_doubles_the_lifesteal_of_crits() -> void:
	var rules := CardHitRules.new()
	rules.crit_lifesteal_factor = 2.0
	var effects := CardHitEffects.create(_rng)
	effects.configure(rules, {}, CardHitStats.new())
	var crit := AbilityHit.create("1", 100.0)
	crit.is_crit = true

	assert_eq(effects.get_lifesteal_factor(crit), 2.0)
	assert_eq(effects.get_lifesteal_factor(AbilityHit.create("1", 100.0)), 1.0)


func test_without_cards_a_hit_stays_as_it_is() -> void:
	var enemy := _spawn()
	var hit := _hit(enemy)

	assert_almost_eq(_damage_of(hit, enemy), 100.0, 0.01)
	assert_false(hit.is_crit)

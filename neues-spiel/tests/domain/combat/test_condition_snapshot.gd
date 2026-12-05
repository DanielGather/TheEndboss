extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Was sich an den Zuständen eines Gegners seit dem
# letzten Bild geändert hat (`ConditionSnapshot`): Daraus spielt die Ansicht die Auflege-Töne und
# die Höhepunkte (Zerspringen beim Auftauen, Blitzeinschlag beim Krit auf geschockt, Flammenzunge
# beim Lauffeuer). Nur steigende Flanken zählen, sonst klänge jeder Feuer-Treffer.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const MAX_HP: float = 100.0

var _rules: StatusEffectConfig
var _conditions: EnemyConditions


func before_all() -> void:
	_rules = load(CONFIG_PATH) as StatusEffectConfig


func before_each() -> void:
	_conditions = EnemyConditions.new()


func _apply(element: Element.Kind, damage: float) -> void:
	var status := StatusParams.for_element(_rules, element, 0.0)
	_conditions.apply(status, damage, &"test", MAX_HP, false)


func _changes(before: ConditionSnapshot) -> Array[ConditionSnapshot.Change]:
	return ConditionSnapshot.of_enemy(_conditions).get_changes_since(before)


func test_a_new_burning_enemy_reports_the_burn_once() -> void:
	_apply(Element.Kind.FIRE, 10.0)

	assert_eq(
		_changes(null), [ConditionSnapshot.Change.BURN_STARTED] as Array[ConditionSnapshot.Change]
	)
	var before := ConditionSnapshot.of_enemy(_conditions)
	_apply(Element.Kind.FIRE, 10.0)
	assert_eq(_changes(before), [] as Array[ConditionSnapshot.Change], "brennt schon")


func test_chill_and_shock_are_reported_when_they_start() -> void:
	var before := ConditionSnapshot.of_enemy(_conditions)
	_apply(Element.Kind.FROST, 1.0)
	_apply(Element.Kind.LIGHTNING, 1.0)

	var changes := _changes(before)

	assert_has(changes, ConditionSnapshot.Change.CHILL_STARTED)
	assert_has(changes, ConditionSnapshot.Change.SHOCK_STARTED)
	assert_eq(changes.size(), 2)


func test_freezing_and_thawing_are_reported() -> void:
	var before := ConditionSnapshot.of_enemy(_conditions)
	_apply(Element.Kind.FROST, MAX_HP)

	assert_eq(
		_changes(before),
		[ConditionSnapshot.Change.FROZE] as Array[ConditionSnapshot.Change],
		"kein eigener Ton für die Kälte"
	)
	var frozen := ConditionSnapshot.of_enemy(_conditions)
	assert_true(frozen.is_frozen)
	_conditions.chill.advance(_rules.freeze_duration_ms + 1.0)
	assert_eq(
		_changes(frozen), [ConditionSnapshot.Change.THAWED] as Array[ConditionSnapshot.Change]
	)


func test_a_crit_on_a_shocked_enemy_is_reported_per_crit() -> void:
	_apply(Element.Kind.LIGHTNING, 1.0)
	var before := ConditionSnapshot.of_enemy(_conditions)

	_conditions.shock.crits_taken += 1

	assert_eq(
		_changes(before), [ConditionSnapshot.Change.SHOCK_CRIT] as Array[ConditionSnapshot.Change]
	)


func test_a_caught_burn_is_reported_with_where_it_came_from() -> void:
	var source := EnemyConditions.new()
	source.apply(
		StatusParams.for_element(_rules, Element.Kind.FIRE, 0.0), 10.0, &"test", MAX_HP, false
	)
	var before := ConditionSnapshot.of_enemy(_conditions)

	_conditions.burn.catch_from(source.burn, 1.0, Vector2(30.0, 40.0))

	var now := ConditionSnapshot.of_enemy(_conditions)
	assert_has(now.get_changes_since(before), ConditionSnapshot.Change.BURN_CAUGHT)
	assert_eq(now.burn_caught_from, Vector2(30.0, 40.0))


func test_the_key_changes_with_every_change_and_only_then() -> void:
	var empty_key := ConditionSnapshot.key_of_enemy(_conditions)
	assert_eq(empty_key, 0, "nichts")
	_apply(Element.Kind.FIRE, 10.0)
	var burning_key := ConditionSnapshot.key_of_enemy(_conditions)
	assert_ne(burning_key, empty_key)
	_apply(Element.Kind.FIRE, 10.0)
	assert_eq(ConditionSnapshot.key_of_enemy(_conditions), burning_key, "brennt weiter")
	_apply(Element.Kind.LIGHTNING, 1.0)
	var shocked_key := ConditionSnapshot.key_of_enemy(_conditions)
	_conditions.shock.crits_taken += 1
	assert_ne(ConditionSnapshot.key_of_enemy(_conditions), shocked_key, "ein Krit")
	var crit_key := ConditionSnapshot.key_of_enemy(_conditions)
	_conditions.burn.catch_from(_conditions.burn, 1.0)
	assert_ne(ConditionSnapshot.key_of_enemy(_conditions), crit_key, "Lauffeuer")


func test_the_frozen_strength_grows_over_the_grow_time() -> void:
	_apply(Element.Kind.FROST, MAX_HP)
	_conditions.chill.advance(50.0)

	assert_almost_eq(ConditionStrengths.of_enemy(_conditions, 200.0).frozen, 0.25, 0.0001)
	assert_eq(ConditionStrengths.of_enemy(_conditions).frozen, 1.0, "ohne Wachsen sofort")
	_conditions.chill.advance(500.0)
	assert_eq(ConditionStrengths.of_enemy(_conditions, 200.0).frozen, 1.0)


func test_the_boss_reports_brittle_as_frozen_and_thawed() -> void:
	var boss_conditions := BossConditions.create(_rules)
	var before := ConditionSnapshot.of_boss_target(boss_conditions.get_target(1))
	boss_conditions.apply(1, Element.Kind.FROST, 0.0, 1000.0, 1000.0)
	var target := boss_conditions.get_target(1)

	assert_true(target.frost.is_brittle())
	assert_has(
		ConditionSnapshot.of_boss_target(target).get_changes_since(before),
		ConditionSnapshot.Change.FROZE
	)

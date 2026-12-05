extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7): Wie stark jeder Zustand zu sehen ist (0 bis 1), aus
# den Zuständen eines Gegners oder eines Boss-Ziels. Das bekommt der Shader der Zustände; Werte aus
# der echten Config.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const MAX_HP: float = 1000.0
const TOLERANCE: float = 0.0001

var _rules: StatusEffectConfig


func before_all() -> void:
	_rules = load(CONFIG_PATH) as StatusEffectConfig


func _apply(conditions: EnemyConditions, element: Element.Kind, damage: float) -> void:
	var status := StatusParams.for_element(_rules, element, 0.0)
	conditions.apply(status, damage, &"test", MAX_HP, false)


## Frostschaden, der die Kälte genau auf `chill` (0 bis 100) bringt.
func _damage_for_chill(chill: float) -> float:
	return chill / _rules.chill_buildup_factor * MAX_HP


func test_an_enemy_without_condition_shows_nothing() -> void:
	var strengths := ConditionStrengths.of_enemy(EnemyConditions.new())

	assert_true(strengths.is_empty())
	assert_eq(strengths.get_conditions_vector(), Vector4.ZERO)


func test_burning_and_shocked_show_full_strength() -> void:
	var conditions := EnemyConditions.new()
	_apply(conditions, Element.Kind.FIRE, 10.0)
	_apply(conditions, Element.Kind.LIGHTNING, 10.0)

	var strengths := ConditionStrengths.of_enemy(conditions)

	assert_eq(strengths.burn, 1.0)
	assert_eq(strengths.shock, 1.0)
	assert_eq(strengths.chill, 0.0)
	assert_false(strengths.is_empty())


func test_chill_shows_the_share_of_the_full_cold() -> void:
	var conditions := EnemyConditions.new()
	_apply(conditions, Element.Kind.FROST, _damage_for_chill(40.0))

	var strengths := ConditionStrengths.of_enemy(conditions)

	assert_almost_eq(strengths.chill, 0.4, TOLERANCE)
	assert_eq(strengths.frozen, 0.0)


func test_a_frozen_enemy_shows_full_cold_and_frozen() -> void:
	var conditions := EnemyConditions.new()
	_apply(conditions, Element.Kind.FROST, _damage_for_chill(EnemyChill.MAX_CHILL))

	var strengths := ConditionStrengths.of_enemy(conditions)

	assert_true(conditions.chill.is_frozen(), "Vorbedingung")
	assert_eq(strengths.frozen, 1.0)
	assert_eq(strengths.chill, 1.0)


func test_conditions_end_with_their_time() -> void:
	var conditions := EnemyConditions.new()
	_apply(conditions, Element.Kind.FIRE, 10.0)
	_apply(conditions, Element.Kind.LIGHTNING, 10.0)
	conditions.advance(maxf(_rules.burn_duration_ms, _rules.shock_duration_ms) + 1.0)

	assert_true(ConditionStrengths.of_enemy(conditions).is_empty())


func test_the_vector_of_an_enemy_matches_its_strengths() -> void:
	# Nachbesserung 7b: Die Ansicht fragt je Bild nur den Vektor (ohne neues Objekt).
	var growing := 250.0
	var conditions := EnemyConditions.new()
	assert_eq(ConditionStrengths.vector_of_enemy(conditions), Vector4.ZERO)
	_apply(conditions, Element.Kind.FIRE, 10.0)
	_apply(conditions, Element.Kind.FROST, _damage_for_chill(40.0))
	var partly := ConditionStrengths.vector_of_enemy(conditions)
	assert_eq(partly.x, 1.0)
	assert_almost_eq(partly.y, 0.4, TOLERANCE)
	assert_eq(partly.z, 0.0)
	assert_eq(partly.w, 0.0)
	_apply(conditions, Element.Kind.LIGHTNING, 10.0)
	_apply(conditions, Element.Kind.FROST, _damage_for_chill(EnemyChill.MAX_CHILL))
	conditions.advance(growing / 2.0)

	var shown := ConditionStrengths.vector_of_enemy(conditions, growing)

	assert_true(conditions.chill.is_frozen(), "Vorbedingung")
	assert_eq(shown, ConditionStrengths.of_enemy(conditions, growing).get_conditions_vector())
	assert_almost_eq(shown.z, 0.5, TOLERANCE, "der Eisblock ist halb zugewachsen")
	assert_eq(shown.y, 1.0)
	assert_eq(ConditionStrengths.from_conditions_vector(shown).get_conditions_vector(), shown)


func test_the_boss_shows_rime_with_the_frost_gauge() -> void:
	var boss := BossConditions.create(_rules)
	var boss_hp := 10000.0
	var half_gauge_damage := 50.0 / _rules.boss_buildup_factor * boss_hp
	boss.apply(0, Element.Kind.FROST, 0.0, half_gauge_damage, boss_hp)

	var strengths := ConditionStrengths.of_boss_target(boss.get_target(0))

	assert_almost_eq(strengths.chill, 0.5, TOLERANCE)
	assert_eq(strengths.brittle, 0.0)
	assert_eq(strengths.frozen, 0.0, "Bosse frieren nie ein")


func test_a_brittle_boss_shows_ice_and_the_cracks_grow_with_its_time() -> void:
	var boss := BossConditions.create(_rules)
	var boss_hp := 10000.0
	var full_gauge_damage := BossFrostGauge.MAX_FROST / _rules.boss_buildup_factor * boss_hp
	boss.apply(0, Element.Kind.FROST, 0.0, full_gauge_damage, boss_hp)
	var target := boss.get_target(0)
	assert_true(target.frost.is_brittle(), "Vorbedingung")

	var fresh := ConditionStrengths.of_boss_target(target)
	boss.advance(_rules.brittle_duration_ms / 2.0)
	var halfway := ConditionStrengths.of_boss_target(target)

	assert_eq(fresh.brittle, 1.0)
	assert_eq(fresh.chill, 0.0, "spröde statt Reif")
	assert_almost_eq(fresh.brittle_progress, 0.0, TOLERANCE)
	assert_almost_eq(halfway.brittle_progress, 0.5, TOLERANCE)


func test_a_boss_target_without_conditions_shows_nothing() -> void:
	assert_true(ConditionStrengths.of_boss_target(null).is_empty())

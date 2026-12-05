extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): Zauberecho und Ruhepol an den Werten des
# Start-Zaubers im Dungeon (`DungeonSpellcaster._apply_keystones`): Die Abklingzeit wird 80 %
# länger, Explosion und Flächen wachsen im Stillstand um 50 % und schrumpfen in Bewegung um 25 %.
# Werte aus der echten `passive_tree.tres`.

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001

var _tree: PassiveTreeConfig


func before_all() -> void:
	_tree = load(TREE_PATH) as PassiveTreeConfig


func _rules(keystone_ids: Array[StringName]) -> CharacterRules:
	var rules: Array[PassiveRuleDef] = []
	for keystone in _tree.keystones:
		if keystone_ids.has(keystone.id):
			rules.append(keystone.bonus.rules[0])
	return CharacterRules.create(rules)


func _stats() -> EffectiveAbilityStats:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	var stats := EffectiveAbilityStats.create(
		10.0, 500.0, 300.0, 700.0, 0.0, 2.0, 0.0, plans, 0, 40.0, 1.0
	)
	stats.area_factor = 1.2
	return stats


func test_spell_echo_lengthens_the_cooldown() -> void:
	var rules := _rules([&"zauberecho"])

	var adapted := DungeonSpellcaster._apply_keystones(_stats(), rules, false)

	assert_almost_eq(
		adapted.cooldown_ms, 500.0 * rules.get_spell_echo().get_cooldown_factor(), TOLERANCE
	)
	assert_almost_eq(adapted.area_factor, 1.2, TOLERANCE, "ohne Ruhepol unverändert")


func test_calm_center_scales_the_areas_by_standstill() -> void:
	var rules := _rules([&"ruhepol"])

	var standing := DungeonSpellcaster._apply_keystones(_stats(), rules, true)
	var moving := DungeonSpellcaster._apply_keystones(_stats(), rules, false)

	assert_almost_eq(standing.area_factor, 1.2 * 1.5, TOLERANCE)
	assert_almost_eq(standing.explosion_radius_px, 40.0 * 1.5, TOLERANCE)
	assert_almost_eq(moving.area_factor, 1.2 * 0.75, TOLERANCE)
	assert_almost_eq(moving.cooldown_ms, 500.0, TOLERANCE, "ohne Zauberecho unverändert")


func test_without_keystones_nothing_changes() -> void:
	var stats := _stats()

	assert_same(
		DungeonSpellcaster._apply_keystones(stats, CharacterRules.create_empty(), true), stats
	)

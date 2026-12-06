extends GutTest

# Portiert aus equipment.config.test.ts (TheIdle), 3 Tests.
#
# Die Referenz prüft dort die festen Werte von Kupferhut und Kupferschultern (EQUIPMENT_ITEM_DEFS).
# Seit dem Item-Umbau (PRD Item-Affixe 4.1) hat ein Stück keine festen Werte mehr: Es zählt mit
# seinen gewürfelten (`ActiveItem.rolled_stats`). Von Hand aus der gear_affix_config.tres: Der Helm
# würfelt Leben T6 als Grundwert (6 * 1,5 = 9) und Lebensregeneration T6 (0,04); die Schulterplatten
# Leben T5 als Grundwert (12 * 1,5 = 18) und Lebensregeneration T5 (0,08), alle mit Wurf 0.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


## Basiswerte: Leben 100, Lebensregeneration 1, alles andere aus der Config.
func _base_stats() -> StatBlock:
	var base_stats := StatCalculator.create_base_stats(_game_content.character_config)
	base_stats.max_hp = 100.0
	base_stats.hp_regen = 1.0
	return base_stats


func _compute_with_active_items(active_items: Array[ActiveItem]) -> FinalStats:
	return StatCalculator.compute_stats(
		_base_stats(),
		active_items,
		_game_content.get_equipment_stats_by_item_id(),
		_game_content.character_config
	)


func _rolled(item_affixes: ItemAffixes) -> StatBlock:
	return GearAffixValues.to_stat_block(item_affixes, _game_content.gear_affixes)


func test_a_helm_grants_its_rolled_hp_and_regen_in_the_active_grid() -> void:
	var active_items: Array[ActiveItem] = [
		ActiveItem.create("gear_head", 0.0, null, 1.0, null, _rolled(SaveFixture.hat_values()))
	]

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 109.0)
	assert_almost_eq(result.hp_regen.total, 1.04, CLOSE_ENOUGH)


func test_a_helm_has_no_effect_when_it_is_not_in_the_active_grid() -> void:
	var active_items: Array[ActiveItem] = []

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 100.0)
	assert_eq(result.hp_regen.total, 1.0)


func test_a_helm_without_rolled_values_grants_nothing() -> void:
	var active_items: Array[ActiveItem] = [ActiveItem.create("gear_head", 0.0)]

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 100.0)
	assert_eq(result.hp_regen.total, 1.0)


func test_shoulders_grant_their_rolled_hp_and_regen_in_the_active_grid() -> void:
	var shoulder_values := SaveFixture.rolled_piece(
		&"life", 5, 0.0, [SaveFixture.rolled(&"life_regen", 5, 0.0)]
	)
	var active_items: Array[ActiveItem] = [
		ActiveItem.create("gear_shoulders", 0.0, null, 1.0, null, _rolled(shoulder_values))
	]

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 118.0)
	assert_almost_eq(result.hp_regen.total, 1.08, CLOSE_ENOUGH)

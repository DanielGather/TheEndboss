extends GutTest

# Portiert aus equipment.config.test.ts (TheIdle), 3 Tests.
#
# Die Items kommen aus der echten Config (`game_content.tres`), wie die Referenz-Tests EQUIPMENT_
# ITEM_DEFS importieren. Offen aus Phase 1: Die Config in TheIdle hat für den Kupferhut 5 Leben und
# 0,05 Leben/s, der Test dort erwartet +10 und +0,25 und ist deshalb rot. Entschieden (siehe
# docs/migration/NOTES.md): Die Config-Werte gelten, der Test erwartet hier +5 und +0,05.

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


func test_copper_hat_grants_5_hp_and_0_05_regen_per_second_in_the_active_grid() -> void:
	var active_items: Array[ActiveItem] = [ActiveItem.create("iron_hat", 0.0)]

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 105.0)
	assert_almost_eq(result.hp_regen.total, 1.05, CLOSE_ENOUGH)


func test_copper_hat_has_no_effect_when_it_is_not_in_the_active_grid() -> void:
	var active_items: Array[ActiveItem] = []

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 100.0)
	assert_eq(result.hp_regen.total, 1.0)


func test_copper_shoulders_grant_15_hp_and_0_15_regen_per_second_in_the_active_grid() -> void:
	var active_items: Array[ActiveItem] = [ActiveItem.create("iron_shoulders", 0.0)]

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 115.0)
	assert_almost_eq(result.hp_regen.total, 1.15, CLOSE_ENOUGH)

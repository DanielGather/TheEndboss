extends GutTest

# Portiert aus equipment.config.test.ts (TheIdle), 3 Tests.
#
# Die Items sind hier Fixtures mit den Werten der Tests (Kupferhut +10 Leben und +0,25 Leben/s,
# Kupferschultern +15 und +0,15). Die echten Ausrüstungs-Items als .tres entstehen in Phase 2
# mit der Item-Hierarchie; dann laufen diese Tests gegen sie. Offen: Die Config in TheIdle hat
# für den Kupferhut 5 und 0,05, der Test dort ist deshalb rot (siehe docs/migration/NOTES.md).

const CHARACTER_CONFIG_PATH: String = "res://src/config/character_config.tres"
const CLOSE_ENOUGH: float = 0.0001

var _character_config: CharacterConfig
var _equipment_stats: Dictionary[String, StatBlock]


func before_all() -> void:
	_character_config = load(CHARACTER_CONFIG_PATH) as CharacterConfig


func before_each() -> void:
	_equipment_stats = {
		"iron_hat":
		StatBlock.with_values({Stats.StatKey.MAX_HP: 10.0, Stats.StatKey.HP_REGEN: 0.25}),
		"iron_shoulders":
		StatBlock.with_values({Stats.StatKey.MAX_HP: 15.0, Stats.StatKey.HP_REGEN: 0.15}),
	}


## Basiswerte: Leben 100, Lebensregeneration 1, alles andere aus der Config.
func _base_stats() -> StatBlock:
	var base_stats := StatCalculator.create_base_stats(_character_config)
	base_stats.max_hp = 100.0
	base_stats.hp_regen = 1.0
	return base_stats


func _compute_with_active_items(active_items: Array[ActiveItem]) -> FinalStats:
	return StatCalculator.compute_stats(
		_base_stats(), active_items, _equipment_stats, _character_config
	)


func test_copper_hat_grants_10_hp_and_0_25_regen_per_second_in_the_active_grid() -> void:
	var active_items: Array[ActiveItem] = [ActiveItem.create("iron_hat", 0.0)]

	var result := _compute_with_active_items(active_items)

	assert_eq(result.max_hp.total, 110.0)
	assert_almost_eq(result.hp_regen.total, 1.25, CLOSE_ENOUGH)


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

extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 6.1 Punkt 7 und 8, seit PRD_Rahmen_Umrandung 3.3 mit Typen):
# Der Rahmenbonus wirkt je Wert und wird mit dem Upgrade-Bonus multipliziert:
# wert x (1 + upgrade) x (1 + Rahmenbonus dieses Werts).
#
# Erwartete Werte (aus der Config, von Hand): Der Warlock-Helm (2x2) der Tests würfelt +9 Leben und
# +0,04 Regeneration (`SaveFixture.hat_values`). Der Keilrahmen hat bei Spalte 1, Zeile 1 ein
# 2x2-Bonusfeld; mit dem Typ Leben (ein Wert, +25 %) bekommt der Helm dort 11,25 Leben, die
# Regeneration bleibt. Upgrade-Stufe 1 (+5 %): 9 x 1,05 x 1,25 = 11,8125.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001
const LIFE_TYPE: Dictionary[String, String] = {"frame-1": "leben"}

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _wedge_with_hat(hat_column: int, hat_row: int) -> Array[GridItemEntry]:
	return [
		GridFixture.entry("frame-1", "copper_wedge_frame", 0, 0),
		GridFixture.entry("hat-1", "warlock_helm", hat_column, hat_row),
	]


func _final_stats(
	active_grid: Array[GridItemEntry], item_upgrades: Dictionary[String, int] = {}
) -> FinalStats:
	return CharacterStats.compute_final_stats(
		active_grid,
		item_upgrades,
		_game_content,
		{},
		null,
		null,
		LIFE_TYPE,
		{},
		0,
		null,
		SaveFixture.gear_store({"hat-1": SaveFixture.hat_values()})
	)


func _base_hp() -> float:
	return _game_content.character_config.get_range(Stats.StatKey.MAX_HP).default_value


func test_an_item_in_the_frame_gets_the_bonus_of_the_type_on_that_value() -> void:
	var final_stats := _final_stats(_wedge_with_hat(1, 1))

	assert_almost_eq(final_stats.max_hp.total, _base_hp() + 11.25, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.hp_regen.flat_bonus, 0.04, CLOSE_ENOUGH, "anderer Wert")


func test_an_item_outside_the_frame_gets_no_bonus() -> void:
	var final_stats := _final_stats(_wedge_with_hat(6, 0))

	assert_almost_eq(final_stats.max_hp.total, _base_hp() + 9.0, CLOSE_ENOUGH)
	assert_eq(final_stats.max_hp.frame_bonus, 0.0)


func test_the_frame_part_is_listed_separately_in_the_breakdown() -> void:
	var breakdown := _final_stats(_wedge_with_hat(1, 1)).max_hp

	assert_almost_eq(breakdown.flat_bonus, 11.25, CLOSE_ENOUGH, "Ausrüstung samt Rahmen")
	assert_almost_eq(breakdown.frame_bonus, 2.25, CLOSE_ENOUGH, "davon der Rahmen")


func test_the_frame_bonus_is_multiplied_with_the_upgrade_bonus() -> void:
	var final_stats := _final_stats(_wedge_with_hat(1, 1), {"hat-1": 1})

	assert_almost_eq(final_stats.max_hp.flat_bonus, 11.8125, CLOSE_ENOUGH)


func test_the_frame_itself_gives_no_values() -> void:
	var final_stats := _final_stats([GridFixture.entry("frame-1", "copper_wedge_frame", 0, 0)])

	assert_almost_eq(final_stats.max_hp.total, _base_hp(), CLOSE_ENOUGH)


func test_the_item_tooltip_values_include_the_frame_bonus_per_value() -> void:
	var bonus := StatBlock.with_values({Stats.StatKey.MAX_HP: 0.10})

	var stats := CharacterStats.compute_item_stats(
		"warlock_helm", 0, _game_content, bonus, 1.0, null, SaveFixture.hat_values()
	)

	assert_almost_eq(stats.max_hp, 9.9, CLOSE_ENOUGH)
	assert_almost_eq(stats.hp_regen, 0.04, CLOSE_ENOUGH)


func test_the_item_tooltip_values_without_a_frame_are_unchanged() -> void:
	var stats := CharacterStats.compute_item_stats(
		"warlock_helm", 0, _game_content, null, 1.0, null, SaveFixture.hat_values()
	)

	assert_almost_eq(stats.max_hp, 9.0, CLOSE_ENOUGH)

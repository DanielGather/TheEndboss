extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 9, "Endwerte"): Schmuck wirkt nur im aktiven
# Raster, und eine Fassung vom Typ Präzision gibt dem Ring +25 % (bei voller Fläche +35 %) auf seine
# Krit-Chance (PRD_Rahmen_Umrandung).
# Erwartet aus der Config (von Hand): Kupferring +0,015 Krit-Chance, Kupferkette +0,05 Krit-Schaden,
# Siegelring +0,01 Krit-Chance und +0,03 Krit-Schaden. Die Fassung (copper_setting_frame) hat ein
# einziges Bonusfeld in der Mitte (Spalte 1, Zeile 1); mit einem Ring ist es sofort voll: +35 %.

const PRECISION: Dictionary[String, String] = {"frame-1": "praezision"}

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.00001

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _final_stats(active_grid: Array[GridItemEntry]) -> FinalStats:
	return CharacterStats.compute_final_stats(
		active_grid, {}, _game_content, {}, null, null, PRECISION
	)


func _base_crit_chance() -> float:
	return _final_stats([]).crit_chance.total


func _base_crit_damage() -> float:
	return _final_stats([]).crit_damage.total


func test_a_copper_ring_in_the_active_grid_gives_1_5_percent_crit_chance() -> void:
	var final_stats := _final_stats([GridFixture.entry("ring-1", "copper_ring", 0, 0)])

	assert_almost_eq(final_stats.crit_chance.total, _base_crit_chance() + 0.015, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.crit_damage.total, _base_crit_damage(), CLOSE_ENOUGH)


func test_a_ring_that_is_not_in_the_active_grid_changes_nothing() -> void:
	# Das Lager fließt nicht in die Endwerte ein: Mit leerem aktivem Raster bleibt alles Basis.
	var final_stats := _final_stats([])

	assert_almost_eq(final_stats.crit_chance.total, _base_crit_chance(), CLOSE_ENOUGH)


func test_a_copper_necklace_gives_5_percent_crit_damage() -> void:
	var final_stats := _final_stats([GridFixture.entry("neck-1", "copper_necklace", 0, 0)])

	assert_almost_eq(final_stats.crit_damage.total, _base_crit_damage() + 0.05, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.crit_chance.total, _base_crit_chance(), CLOSE_ENOUGH)


func test_the_signet_ring_gives_both_crit_values() -> void:
	var final_stats := _final_stats([GridFixture.entry("ring-1", "copper_signet_ring", 0, 0)])

	assert_almost_eq(final_stats.crit_chance.total, _base_crit_chance() + 0.01, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.crit_damage.total, _base_crit_damage() + 0.03, CLOSE_ENOUGH)


func test_a_ring_in_a_setting_frame_gets_the_full_frame_bonus_of_35_percent() -> void:
	var final_stats := _final_stats(
		[
			GridFixture.entry("frame-1", "copper_setting_frame", 0, 0),
			GridFixture.entry("ring-1", "copper_ring", 1, 1),
		]
	)

	assert_almost_eq(
		final_stats.crit_chance.total, _base_crit_chance() + 0.015 * 1.35, CLOSE_ENOUGH
	)


func test_a_ring_next_to_the_setting_frame_gets_no_bonus() -> void:
	var final_stats := _final_stats(
		[
			GridFixture.entry("frame-1", "copper_setting_frame", 0, 0),
			GridFixture.entry("ring-1", "copper_ring", 4, 0),
		]
	)

	assert_almost_eq(final_stats.crit_chance.total, _base_crit_chance() + 0.015, CLOSE_ENOUGH)


func test_a_necklace_that_only_half_covers_a_bonus_cell_gets_no_frame_bonus() -> void:
	# Die Kupferkette ist 1x2. Auf Spalte 1, Zeile 1 der Fassung liegt sie mit einem Feld auf dem
	# Bonusfeld und mit dem anderen auf einem Rahmenfeld: Sie liegt nicht komplett auf Bonusfeldern.
	var final_stats := _final_stats(
		[
			GridFixture.entry("frame-1", "copper_setting_frame", 0, 0),
			GridFixture.entry("neck-1", "copper_necklace", 1, 1),
		]
	)

	assert_almost_eq(final_stats.crit_damage.total, _base_crit_damage() + 0.05, CLOSE_ENOUGH)

extends GutTest

# Neu (PRD Elemente und Zustände 8.1 bis 8.3, Etappe 5): Die Rahmen-Typen "Weite" und "Nachwirkung"
# verstärken keine Items, sondern geben je belegtem Bonusfeld ihren Wert direkt (Wirkungsbereich
# bzw. Zustandsstärke), mit voller Fläche `complete_bonus` mehr. Von Hand: gear_head (2x2) bei
# Spalte 1, Zeile 1 belegt 4 der 9 Bonusfelder des Keilrahmens; Weite gibt 4 x 2,5 % = 10 %
# Wirkungsbereich, Nachwirkung 4 x 5 % = 20 % Zustandsstärke. Der Wert läuft durch die Gewichtung
# des Dungeons und den Lauf bis in den Radius der Feuerwelle.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _final_stats(type_id: String) -> FinalStats:
	var grid: Array[GridItemEntry] = [
		GridFixture.entry("frame-1", "copper_wedge_frame", 0, 0),
		GridFixture.entry("hat-1", "gear_head", 1, 1),
	]
	var types: Dictionary[String, String] = {"frame-1": type_id}
	return CharacterStats.compute_final_stats(
		grid,
		{},
		_game_content,
		{},
		null,
		null,
		types,
		{},
		0,
		null,
		SaveFixture.gear_store({"hat-1": SaveFixture.hat_values()})
	)


func _per_cell(type_id: String) -> float:
	return _game_content.frame_types.get_type(type_id).flat_bonus_per_cell


func test_weite_gives_area_of_effect_per_filled_cell() -> void:
	var breakdown := _final_stats("weite").area_of_effect

	assert_almost_eq(breakdown.total, 4.0 * _per_cell("weite"), CLOSE_ENOUGH)
	assert_almost_eq(breakdown.frame_bonus, 4.0 * _per_cell("weite"), CLOSE_ENOUGH, "Rahmen")


func test_nachwirkung_gives_status_power_and_leaves_the_hat_alone() -> void:
	var final_stats := _final_stats("nachwirkung")

	assert_almost_eq(final_stats.status_power.total, 4.0 * _per_cell("nachwirkung"), CLOSE_ENOUGH)
	# Der Helm würfelt 9 Leben (`SaveFixture.hat_values`).
	assert_almost_eq(final_stats.max_hp.flat_bonus, 9.0, CLOSE_ENOUGH, "Helm ohne Rahmenbonus")
	assert_eq(final_stats.area_of_effect.total, 0.0)


func test_the_area_reaches_the_radius_of_the_fire_wave_in_the_dungeon() -> void:
	var dungeon_stats := DungeonStatCalc.compute_dungeon_stats(_final_stats("weite"), _game_content)
	var character := AbilityCharacterStats.from_final_stats(
		dungeon_stats, _game_content.character_config
	)
	var in_run := character.with_run_bonuses(AbilityEffectTally.new())
	var config := _game_content.dungeon.abilities.firewave

	var stats := FirewaveStats.compute(config, in_run)

	var expected_factor := 1.0 + 4.0 * _per_cell("weite")
	assert_almost_eq(stats.radius_px, config.radius_px * expected_factor, CLOSE_ENOUGH)


# Neu (PRD Barriere, Schwarzglut und Verderben 4.2, Etappe 1): Schutz gibt je belegtem Feld Barriere
# (4 Felder = 4 x flat_bonus_per_cell), auch nach der Gewichtung des Dungeons (Gewicht 1).
func test_schutz_gives_barrier_per_filled_cell_also_in_the_dungeon() -> void:
	var final_stats := _final_stats("schutz")
	var dungeon_stats := DungeonStatCalc.compute_dungeon_stats(final_stats, _game_content)

	assert_almost_eq(final_stats.barrier.total, 4.0 * _per_cell("schutz"), CLOSE_ENOUGH)
	assert_almost_eq(final_stats.barrier.frame_bonus, 4.0 * _per_cell("schutz"), CLOSE_ENOUGH)
	assert_almost_eq(dungeon_stats.barrier.total, 4.0 * _per_cell("schutz"), CLOSE_ENOUGH)

extends GutTest

# Neu (PRD Boss-Bedingungen, Abschnitt 3): Die Grundform jedes Bosses ist auf eine Referenzfigur
# gestellt. Sie gewinnt ohne Bedingung 40 bis 70 % von 40 simulierten Kämpfen, und ein Kampf dauert
# in der Mitte 2 bis 3 Minuten.

const RUNS: int = 40
const FIGURES: Dictionary[String, String] = {
	"warlock": "Viel gegrindet",
	"deathknight": "Mittleres Gear",
	"soul_shepherd": "Deathknight-Gear",
	"archivist": "Endgear",
}

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func test_the_warlock_fits_his_figure() -> void:
	_assert_fits("warlock")


func test_the_deathknight_fits_his_figure() -> void:
	_assert_fits("deathknight")


func test_the_soul_shepherd_fits_his_figure() -> void:
	_assert_fits("soul_shepherd")


func test_the_archivist_fits_his_figure() -> void:
	_assert_fits("archivist")


func test_the_life_of_the_archivist_does_not_follow_the_gear() -> void:
	var life := _content.simulation.archivist_gameplay.life

	assert_eq(life.hp_scaling_share, 0.0)
	assert_eq(life.damage_scaling_share, 0.0)


func _assert_fits(boss_id: String) -> void:
	var summary := BossSimulationRunner.run_many(boss_id, 1, _fighter(boss_id), _content, RUNS)
	gut.p(
		(
			"%s: %d %% Siege, %d s"
			% [boss_id, roundi(summary.success_rate * 100.0), roundi(summary.median_fight_time_s)]
		)
	)

	assert_between(summary.success_rate, 0.4, 0.7, "%s: Siegquote" % boss_id)
	assert_between(summary.median_fight_time_s, 120.0, 180.0, "%s: Dauer" % boss_id)


func _fighter(boss_id: String) -> SimulatedFighter:
	for figure in _content.balancing.reference_characters:
		if figure.display_name == FIGURES[boss_id]:
			return SimulatedFighter.from_figure(figure, _content)
	fail_test("Die Referenzfigur für %s fehlt." % boss_id)
	return null

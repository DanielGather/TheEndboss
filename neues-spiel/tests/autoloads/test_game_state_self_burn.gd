extends GameStateTestCase

# Item-Umbau Teil 3, Etappe 6 (PRD Boss-Ressourcen und Unikate 5.3, 5.4): Der Glutträger im aktiven
# Raster bringt den Selbstbrand zu den Regeln der Figur (`get_character_rules`), über dieselbe
# Sammelstelle wie die Effekte (`GearAffixEffects`). Im Lager wirkt er nicht. Der Anteil kommt aus
# `unique_ember_bearer.tres` (1,5 % je Sekunde).

const BEARER: String = "unique_ember_bearer"
const CLOSE_ENOUGH: float = 0.0001


func _character(in_active_grid: bool) -> SaveData:
	var save_data := SaveData.create_new(game_content)
	var values := SaveFixture.rolled_piece(&"life", 3, 0.5, [], 0, "warlock")
	return SaveFixture.with_gear_piece(
		save_data, "bearer-1", BEARER, values, in_active_grid, game_content
	)


func test_the_worn_ember_bearer_makes_the_figure_burn() -> void:
	start_with(_character(true))

	var rules := game_state.get_character_rules()

	assert_almost_eq(SelfBurnRule.total_share(rules.get_rules()), 0.015, CLOSE_ENOUGH)
	var vitals := PlayerVitals.create(400.0, null, rules)
	vitals.tick(1000.0)
	assert_almost_eq(vitals.hp, 394.0, CLOSE_ENOUGH, "400 × 1,5 %")


func test_the_ember_bearer_in_the_storage_does_not_burn() -> void:
	start_with(_character(false))

	assert_eq(SelfBurnRule.total_share(game_state.get_character_rules().get_rules()), 0.0)


func test_the_run_warning_says_you_burn() -> void:
	start_with(_character(true))

	assert_eq(game_state.get_unique_run_warnings(), ["Unikat: Du brennst"] as Array[String])

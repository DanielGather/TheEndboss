extends GameStateTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 5.1, Etappe 3): Rune zerlegen über den `GameState`
# (`RuneDismantle.plan_dismantle` entscheidet, der GameState übernimmt den Besitz und speichert).


func test_dismantling_a_rune_gives_black_ember_and_saves() -> void:
	start_with(character_with_inventory({"rune_burst_3": 1}))

	var outcome := game_state.dismantle_rune("rune_burst_3")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.holdings.count_of("rune_burst_3"), 0)
	assert_eq(
		game_state.save_data.holdings.count_of("black_ember"),
		game_content.runes.black_ember.dismantle_quantity
	)
	assert_saved_once()
	assert_signal_emit_count(game_state, "inventory_changed", 1)


func test_a_refused_dismantle_changes_nothing() -> void:
	start_with(character_with_inventory({"rune_burst_2": 1}))

	var outcome := game_state.dismantle_rune("rune_burst_2")

	assert_eq(outcome.code, ErrorCodes.RUNE_DISMANTLE_LEVEL_TOO_LOW)
	assert_eq(game_state.check_rune_dismantle("rune_burst_2").code, outcome.code)
	assert_eq(game_state.save_data.holdings.count_of("rune_burst_2"), 1)
	assert_eq(repository.saved_documents.size(), 0)

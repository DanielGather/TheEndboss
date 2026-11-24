extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Gold 3.1, Etappe 7): `GameState.earn_gold`.


func test_the_gold_is_added_and_saved() -> void:
	start_with(SaveData.create_new(game_content))

	assert_true(game_state.earn_gold(200).is_ok)

	assert_eq(game_state.get_gold_amount(), 200)
	assert_saved_once()
	assert_signal_emit_count(game_state, "gold_changed", 1)


func test_no_gold_changes_nothing() -> void:
	start_with(SaveData.create_new(game_content))

	assert_true(game_state.earn_gold(0).is_ok)

	assert_not_saved()


func test_without_a_game_it_is_refused() -> void:
	assert_eq(game_state.earn_gold(5).code, ErrorCodes.GAME_STATE_NOT_LOADED)

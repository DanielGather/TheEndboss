extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Gold 3.2, Etappe 3): `GameState.sell_items`. Der Kupferhut hat
# kein Rezept mehr (Item-Umbau); er bringt seinen Beute-Wert aus der `GoldConfig`: 10 Gold.


func _hat() -> Array[String]:
	return [HAT]


func test_selling_the_hat_gives_gold_and_saves_once() -> void:
	start_with(character_with_hat_in_the_storage())

	var outcome := game_state.sell_items(_hat())

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_gold_amount(), 10)
	assert_false(game_state.save_data.holdings.has_instance(HAT))
	assert_saved_once()
	assert_signal_emit_count(game_state, "gold_changed", 1)
	assert_signal_emitted(game_state, "grid_changed")


func test_the_active_grid_is_refused_without_effect() -> void:
	start_with(character_with_hat_in_the_active_grid())
	var state_before := game_state.save_data

	var outcome := game_state.sell_items(_hat())

	assert_rejected_without_effect(outcome, ErrorCodes.SALE_NOT_SELLABLE, state_before)


func test_the_check_changes_nothing() -> void:
	start_with(character_with_hat_in_the_storage())

	var check := game_state.check_sale(_hat())

	assert_eq((check as SalePlan).gold_amount, 10)
	assert_eq(game_state.get_gold_amount(), 0)
	assert_not_saved()


func test_without_a_game_there_is_no_gold_and_no_sale() -> void:
	assert_eq(game_state.get_gold_amount(), 0)
	assert_eq(game_state.sell_items(_hat()).code, ErrorCodes.GAME_STATE_NOT_LOADED)

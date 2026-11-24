extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Gold 3.4, Etappe 5): `GameState.upgrade_space`, Lager Stufe 1
# = 300 Gold.


func _with_gold(gold: int, bag_levels: Dictionary[String, int] = {}) -> SaveData:
	var save_data := character_with_hat_in_the_storage()
	return save_data.with_meta_progression(
		save_data.meta_progression.with_economy(EconomyState.create(gold, bag_levels))
	)


func test_the_storage_grows_and_is_announced() -> void:
	start_with(_with_gold(350))

	var outcome := game_state.upgrade_space(ContainerIds.STORAGE)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_gold_amount(), 50)
	assert_eq(game_state.save_data.holdings.growth.storage_gain, Vector2i(0, 1))
	assert_saved_once()
	assert_signal_emitted(game_state, "gold_changed")
	assert_signal_emitted(game_state, "grid_changed")


func test_too_little_gold_changes_nothing() -> void:
	start_with(_with_gold(299))
	var state_before := game_state.save_data

	var outcome := game_state.upgrade_space(ContainerIds.STORAGE)

	assert_rejected_without_effect(outcome, ErrorCodes.SHOP_NOT_ENOUGH_GOLD, state_before)


func test_destroying_an_item_drops_its_upgrade() -> void:
	start_with(_with_gold(0, {HAT: 2} as Dictionary[String, int]))

	assert_true(game_state.destroy_item(HAT).is_ok)

	assert_true(game_state.save_data.meta_progression.economy.bag_upgrades.is_empty())


func test_a_restart_gives_the_storage_its_basic_size() -> void:
	start_with(_with_gold(300))
	game_state.upgrade_space(ContainerIds.STORAGE)

	assert_true(game_state.restart_keeping_records().is_ok)

	assert_eq(game_state.save_data.holdings.growth.storage_gain, Vector2i.ZERO)

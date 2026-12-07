extends GameStateTestCase

# Item-Umbau Teil 2, Etappe 7 (PRD Item-Umschmieden 8): die Dev-Werkzeuge der Werkbank über den
# `GameState`. „Werkbank kostenlos“ (`debug_free_reforge`) lässt jeden Schritt ohne Vorrat laufen
# und bucht nichts ab; `debug_forced_item_corruption` erzwingt den Ausgang des Verderbens (mit
# Kosten, wenn die Werkbank nicht kostenlos ist). Der Helm kommt aus der Krypta (Kupfer).


func before_each() -> void:
	super.before_each()
	game_state.reforge_rng.seed = 21
	game_state.corruption_rng.seed = 5


func _start_with_crypt_hat(inventory: Dictionary[String, int]) -> void:
	var save := character_with_hat_in_the_active_grid(inventory)
	var hat := save.meta_progression.gear.get_affixes(HAT)
	var crypt_hat := ItemAffixes.create(hat.base_value, hat.affixes, hat.socket_count, "crypt")
	start_with(SaveFixture.with_affixes(save, HAT, crypt_hat))


func _gear() -> GearAffixStore:
	return game_state.save_data.meta_progression.gear


func test_the_free_workbench_rerolls_without_resources_and_keeps_the_holdings() -> void:
	_start_with_crypt_hat({})
	game_state.debug_free_reforge = true
	var holdings_before := game_state.save_data.holdings.get_quantities()
	var affixes_before := _gear().get_affixes(HAT).to_dict()

	assert_true(game_state.check_reroll(HAT, "essence_glorious").is_ok)
	var outcome := game_state.reroll_affixes(HAT, "essence_glorious")

	assert_true(outcome.is_ok, outcome.message)
	assert_ne(_gear().get_affixes(HAT).to_dict(), affixes_before)
	assert_eq(game_state.save_data.holdings.get_quantities(), holdings_before)
	assert_saved_once()


func test_the_free_workbench_adds_sockets_rerolls_quality_and_corrupts() -> void:
	_start_with_crypt_hat({})
	game_state.debug_free_reforge = true
	var holdings_before := game_state.save_data.holdings.get_quantities()
	var sockets_before := _gear().get_affixes(HAT).socket_count

	assert_true(game_state.add_socket(HAT).is_ok)
	assert_true(game_state.reroll_quality(HAT).is_ok)
	assert_true(game_state.corrupt_item(HAT).is_ok)

	assert_eq(_gear().get_affixes(HAT).socket_count, sockets_before + 1)
	assert_true(_gear().get_affixes(HAT).is_corrupted)
	assert_eq(game_state.save_data.holdings.get_quantities(), holdings_before)


func test_without_the_switch_the_workbench_still_needs_resources() -> void:
	_start_with_crypt_hat({})

	assert_eq(game_state.check_reroll(HAT, "essence_small").code, ErrorCodes.REFORGE_NO_ESSENCE)
	assert_eq(game_state.check_item_corruption(HAT).code, ErrorCodes.ITEM_CORRUPT_NO_CURRENCY)


func test_a_forced_outcome_is_taken_every_time() -> void:
	for result: ItemCorruption.Result in ItemCorruption.Result.values():
		_start_with_crypt_hat({"black_ember": 1})
		game_state.debug_forced_item_corruption = result

		var outcome := game_state.corrupt_item(HAT)

		assert_true(outcome.is_ok, outcome.message)
		var plan := outcome as ItemCorruptionPlan
		assert_eq(plan.result, result, ItemCorruption.Result.keys()[result])
		assert_eq(game_state.save_data.holdings.count_of("black_ember"), 0, "kostet wie sonst")


func test_a_forced_outcome_without_black_ember_is_refused() -> void:
	_start_with_crypt_hat({})
	game_state.debug_forced_item_corruption = ItemCorruption.Result.OVERLOAD
	var state_before := game_state.save_data

	assert_rejected_without_effect(
		game_state.corrupt_item(HAT), ErrorCodes.ITEM_CORRUPT_NO_CURRENCY, state_before
	)

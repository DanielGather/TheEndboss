extends GameStateTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.1, Etappe 6): Rune verderben über den `GameState`. Je
# Ausgang (die Config lässt nur diesen zu, fester Seed): gespeichert, und der Spielstand besteht die
# Prüfung beim Laden samt JSON-Rundweg (Item-ID und Daten des Stücks passen auch bei Überladen auf
# Stufe 4 und Umformung). Bei „Zerbricht“ bleibt kein Stück.

var _original_runes: RuneCatalog


func before_each() -> void:
	super.before_each()
	_original_runes = game_content.runes
	game_state.corruption_rng.seed = 11


func after_each() -> void:
	game_content.runes = _original_runes


## Das Verderben kennt nur diesen Ausgang (alle anderen Gewichte 0).
func _force(result: RuneCorruption.Result) -> void:
	game_content.runes = _original_runes.duplicate() as RuneCatalog
	var config := _original_runes.corruption.duplicate() as RuneCorruptionConfig
	config.bonus_weight = 1 if result == RuneCorruption.Result.BONUS else 0
	config.overload_weight = 1 if result == RuneCorruption.Result.OVERLOAD else 0
	config.transform_weight = 1 if result == RuneCorruption.Result.TRANSFORM else 0
	config.nothing_weight = 1 if result == RuneCorruption.Result.NOTHING else 0
	config.shatter_weight = 1 if result == RuneCorruption.Result.SHATTER else 0
	game_content.runes.corruption = config


## Der Spielstand übersteht Speichern und Laden (Prüfung gegen den Inhalt, Aufräumen) unverändert.
func _assert_reloads_unchanged() -> void:
	var document := game_state.save_data.to_dict()
	var loaded := SaveData.from_dict(SaveFixture.through_json(document), game_content)
	assert_true(loaded.is_ok, loaded.message)
	if loaded.is_ok:
		assert_eq((loaded as LoadedSave).save_data.to_dict(), document)


func test_every_outcome_but_shattering_leaves_a_piece_that_loads_again() -> void:
	for result: RuneCorruption.Result in [
		RuneCorruption.Result.BONUS,
		RuneCorruption.Result.OVERLOAD,
		RuneCorruption.Result.TRANSFORM,
		RuneCorruption.Result.NOTHING,
	]:
		_force(result)
		start_with(character_with_inventory({"rune_pierce_3": 1, "black_ember": 1}))

		var outcome := game_state.corrupt_rune("rune_pierce_3")

		assert_true(outcome.is_ok, outcome.message)
		var plan := outcome as RuneCorruptionPlan
		assert_eq(plan.roll.result, result)
		assert_saved_once()
		var piece := game_state.get_corrupted_runes().get_rune(plan.instance_id)
		assert_not_null(piece, "Ausgang %d" % result)
		assert_eq(
			game_state.save_data.holdings.find_entry(plan.instance_id).item_id,
			CorruptedRuneItemDef.item_id_for(piece.rune_id, piece.level)
		)
		assert_eq(game_state.save_data.holdings.count_of("rune_pierce_3"), 0)
		assert_eq(game_state.save_data.holdings.count_of("black_ember"), 0)
		_assert_reloads_unchanged()


func test_a_shattered_rune_is_gone_with_its_black_ember() -> void:
	_force(RuneCorruption.Result.SHATTER)
	start_with(character_with_inventory({"rune_pierce_3": 1, "black_ember": 2}))

	var outcome := game_state.corrupt_rune("rune_pierce_3")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq((outcome as RuneCorruptionPlan).instance_id, "")
	assert_eq(game_state.get_corrupted_runes().runes.size(), 0)
	assert_eq(game_state.save_data.holdings.count_of("rune_pierce_3"), 0)
	assert_eq(game_state.save_data.holdings.count_of("black_ember"), 1)
	assert_saved_once()
	_assert_reloads_unchanged()


func test_an_overloaded_piece_can_be_socketed_at_level_four() -> void:
	_force(RuneCorruption.Result.OVERLOAD)
	start_with(
		SaveFixture.with_staff(
			character_with_inventory({"rune_pierce_3": 1, "black_ember": 1}), game_content
		)
	)
	var plan := game_state.corrupt_rune("rune_pierce_3") as RuneCorruptionPlan

	var inserted := game_state.insert_corrupted_rune("test-staff", plan.instance_id, 0)

	assert_true(inserted.is_ok, inserted.message)
	assert_eq((game_state.get_staff_loadout() as StaffLoadout).runes[0].level, 4)
	_assert_reloads_unchanged()


func test_without_black_ember_nothing_changes() -> void:
	start_with(character_with_inventory({"rune_pierce_3": 1}))
	var before := game_state.save_data

	var outcome := game_state.corrupt_rune("rune_pierce_3")

	assert_rejected_without_effect(outcome, ErrorCodes.RUNE_CORRUPT_NO_CURRENCY, before)
	assert_eq(game_state.check_rune_corruption("rune_pierce_3").code, outcome.code)


func test_the_check_does_not_roll() -> void:
	start_with(character_with_inventory({"rune_pierce_3": 1, "black_ember": 1}))
	var state_before := game_state.corruption_rng.state

	assert_true(game_state.check_rune_corruption("rune_pierce_3").is_ok)
	assert_eq(game_state.corruption_rng.state, state_before)

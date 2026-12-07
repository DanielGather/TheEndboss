extends GameStateTestCase

# Item-Umbau Teil 2, Etappen 2 und 3 (PRD Item-Umschmieden 4, 5): die Werkbank über den
# `GameState`. Der Helm der Tests ("hat-1", Grundwert Leben T6, ein Sockel) kommt hier aus der
# Krypta (2 Kupferbarren je Wurf). Gespeichert wird genau einmal, die Endwerte melden sich neu
# (das Stück darf im aktiven Raster liegen, PRD A2), und der Spielstand lädt wieder.


func before_each() -> void:
	super.before_each()
	game_state.reforge_rng.seed = 21


## Der Helm aus der Krypta im aktiven Raster und diese Materialien.
func _start_with_crypt_hat(inventory: Dictionary[String, int]) -> void:
	var save := character_with_hat_in_the_active_grid(inventory)
	var hat := save.meta_progression.gear.get_affixes(HAT)
	var crypt_hat := ItemAffixes.create(hat.base_value, hat.affixes, hat.socket_count, "crypt")
	start_with(SaveFixture.with_affixes(save, HAT, crypt_hat))


func _assert_reloads_unchanged() -> void:
	var document := game_state.save_data.to_dict()
	var loaded := SaveData.from_dict(SaveFixture.through_json(document), game_content)
	assert_true(loaded.is_ok, loaded.message)
	if loaded.is_ok:
		assert_eq((loaded as LoadedSave).save_data.to_dict(), document)


func test_a_reroll_pays_saves_and_reports_new_stats() -> void:
	_start_with_crypt_hat({"essence_glorious": 1, "ingot_copper": 3})
	var before := game_state.save_data.meta_progression.gear.get_affixes(HAT)

	var outcome := game_state.reroll_affixes(HAT, "essence_glorious")

	assert_true(outcome.is_ok, outcome.message)
	var after := game_state.save_data.meta_progression.gear.get_affixes(HAT)
	assert_eq(after.to_dict(), (outcome as ReforgePlan).affixes_after.to_dict())
	assert_eq(after.base_value.to_dict(), before.base_value.to_dict())
	for rolled in after.affixes:
		assert_true(rolled.tier == 4 or rolled.tier == RolledAffix.NO_TIER, "Krypta: höchstens T4")
	assert_eq(game_state.save_data.holdings.count_of("essence_glorious"), 0)
	assert_eq(game_state.save_data.holdings.count_of("ingot_copper"), 1)
	assert_saved_once()
	assert_signal_emitted(game_state, "stats_changed")
	assert_signal_emitted(game_state, "meta_progression_changed")
	assert_signal_emitted(game_state, "inventory_changed")
	_assert_reloads_unchanged()


func test_a_reroll_without_ingots_changes_nothing() -> void:
	_start_with_crypt_hat({"essence_small": 1, "ingot_copper": 1})
	var state_before := game_state.save_data

	assert_eq(game_state.check_reroll(HAT, "essence_small").code, ErrorCodes.REFORGE_NO_MATERIAL)
	assert_rejected_without_effect(
		game_state.reroll_affixes(HAT, "essence_small"),
		ErrorCodes.REFORGE_NO_MATERIAL,
		state_before
	)


func test_the_options_and_the_cost_for_the_window() -> void:
	_start_with_crypt_hat({"essence_large": 2})

	var options := game_state.get_reroll_options(HAT)

	assert_eq(options.size(), 6)
	assert_eq(options[2].essence_item_id, "essence_large")
	assert_eq(options[2].owned_count, 2)
	assert_eq(options[5].effective_window.best_tier, 4, "Glorreich auf Krypta: T4")
	assert_eq(
		game_state.get_reroll_cost(HAT, "essence_large"),
		{"essence_large": 1, "ingot_copper": 2} as Dictionary[String, int]
	)

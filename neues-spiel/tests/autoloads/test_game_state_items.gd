extends GameStateTestCase

# Neu, ohne TS-Vorlage: `upgradeItem` des `gameStore.ts`. Der `GameState` führt `plan_item_upgrade`
# aus. Dazu die Endwerte (Regel 9): Ausrüstung im aktiven Raster zählt, im Lager nicht, mit ihrer
# Upgrade-Stufe. Verschieben und Beute-Abholen stehen in test_game_state_grids.gd.
#
# Erwartete Werte (aus der Config, von Hand): Basis Leben 100 (character_config.tres). Der Helm
# (gear_head, 2 x 2 Zellen) und der Warlock-Helm der Tests würfeln +9 Leben
# (`SaveFixture.hat_values`); Upgrade-Schritte hat nur der Warlock-Helm: +5/+5/+5 % zu 2/4/6
# Eisenbarren. Aktives Raster 4 x 6, Lager 12 x 12.

# Verbessern


func test_upgrading_raises_the_level_and_consumes_the_cost() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 10}))

	var outcome := game_state.upgrade_item(SET_HELM)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.item_upgrades, {SET_HELM: 1})
	assert_eq(
		SaveFixture.material_quantities(game_state.save_data.holdings, game_content),
		{"ingot_iron": 8}
	)


func test_upgrading_an_item_in_the_active_grid_announces_the_stats() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 10}))

	game_state.upgrade_item(SET_HELM)

	assert_signal_emit_count(game_state, "item_upgrades_changed", 1)
	assert_signal_emit_count(game_state, "inventory_changed", 1)
	assert_signal_emit_count(game_state, "stats_changed", 1)
	assert_signal_emit_count(game_state, "grid_changed", 1)


func test_upgrading_an_item_in_the_storage_does_not_announce_the_stats() -> void:
	# Das Lager zählt nicht für die Endwerte: Die Zahlen bleiben, also kommt kein stats_changed.
	start_with(character_with_set_helm_in_the_storage({"ingot_iron": 10}))

	game_state.upgrade_item(SET_HELM)

	assert_signal_emit_count(game_state, "item_upgrades_changed", 1)
	assert_signal_not_emitted(game_state, "stats_changed")


func test_upgrading_saves_once() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 10}))

	game_state.upgrade_item(SET_HELM)

	assert_saved_once()


func test_an_upgrade_raises_the_final_stats_of_an_item_in_the_active_grid() -> void:
	# Warlock-Helm: 9 Leben gewürfelt; Stufe 1 (+5 %): 9 * 1,05 = 9,45.
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 10}))
	assert_almost_eq(game_state.get_final_stats().max_hp.total, 109.0, 0.0001)

	game_state.upgrade_item(SET_HELM)

	assert_almost_eq(game_state.get_final_stats().max_hp.total, 109.45, 0.0001)


func test_upgrading_without_enough_material_is_refused() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 1}))
	var state_before := game_state.save_data

	var outcome := game_state.upgrade_item(SET_HELM)

	assert_rejected_without_effect(outcome, ErrorCodes.ITEM_UPGRADE_MISSING_MATERIALS, state_before)


func test_upgrading_an_unknown_instance_is_refused() -> void:
	start_with(character_with_set_helm_in_the_active_grid({"ingot_iron": 10}))
	var state_before := game_state.save_data

	var outcome := game_state.upgrade_item("no-such-instance")

	assert_rejected_without_effect(outcome, ErrorCodes.ITEM_UPGRADE_UNKNOWN_INSTANCE, state_before)


func test_upgrading_past_the_highest_level_is_refused() -> void:
	var upgrades: Dictionary[String, int] = {SET_HELM: 3}
	start_with(
		character_with_set_helm_in_the_active_grid({"ingot_iron": 50}).with_item_upgrades(upgrades)
	)
	var state_before := game_state.save_data

	var outcome := game_state.upgrade_item(SET_HELM)

	assert_rejected_without_effect(outcome, ErrorCodes.ITEM_UPGRADE_MAX_LEVEL, state_before)


# Zerstören


func test_destroying_removes_the_item_and_its_level_and_saves() -> void:
	var upgrades: Dictionary[String, int] = {SET_HELM: 2}
	start_with(
		character_with_set_helm_in_the_active_grid({"ingot_copper": 10}).with_item_upgrades(
			upgrades
		)
	)

	var outcome := game_state.destroy_item(SET_HELM)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.active_grid.size(), 0)
	assert_eq(game_state.save_data.item_upgrades, {})
	assert_null(game_state.save_data.meta_progression.gear.get_affixes(SET_HELM), "Werte vergessen")
	assert_eq(
		SaveFixture.material_quantities(game_state.save_data.holdings, game_content),
		{"ingot_copper": 10},
		"keine Erstattung"
	)


func test_destroying_an_item_of_the_active_grid_announces_grid_and_stats() -> void:
	start_with(character_with_hat_in_the_active_grid())

	game_state.destroy_item(HAT)

	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_signal_emit_count(game_state, "stats_changed", 1)
	assert_almost_eq(game_state.get_final_stats().max_hp.total, 100.0, 0.0001)


func test_destroying_an_unknown_instance_is_refused() -> void:
	start_with(character_with_hat_in_the_active_grid())
	var state_before := game_state.save_data

	var outcome := game_state.destroy_item("no-such-instance")

	assert_rejected_without_effect(outcome, ErrorCodes.ITEM_DESTROY_UNKNOWN_INSTANCE, state_before)


# Endwerte (Regel 9)


func test_equipment_in_the_active_grid_changes_the_final_stats() -> void:
	start_with(character_with_hat_in_the_active_grid())

	var final_stats := game_state.get_final_stats()

	assert_almost_eq(final_stats.max_hp.total, 109.0, 0.0001)


func test_equipment_in_the_storage_does_not_change_the_final_stats() -> void:
	start_with(character_with_hat_in_the_storage())

	var final_stats := game_state.get_final_stats()

	assert_almost_eq(final_stats.max_hp.total, 100.0, 0.0001)


func test_moving_equipment_between_the_grids_changes_the_final_stats_and_announces_it() -> void:
	start_with(character_with_hat_in_the_storage())
	var move := GridMove.create(HAT, GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0))

	game_state.move_grid_item(move)

	assert_almost_eq(game_state.get_final_stats().max_hp.total, 109.0, 0.0001)
	assert_signal_emit_count(game_state, "stats_changed", 1)

	var back := GridMove.create(HAT, GridLayouts.GridName.STORAGE, GridPlacement.create(8, 8, 0))
	game_state.move_grid_item(back)

	assert_almost_eq(game_state.get_final_stats().max_hp.total, 100.0, 0.0001)
	assert_signal_emit_count(game_state, "stats_changed", 2)


func test_the_final_stats_without_a_game_are_the_base_stats() -> void:
	assert_almost_eq(game_state.get_final_stats().max_hp.total, 100.0, 0.0001)

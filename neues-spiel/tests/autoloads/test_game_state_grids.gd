extends GameStateTestCase

# Neu, ohne TS-Vorlage: `moveGridItem` und `claimBossLoot` des `gameStore.ts`. In TheIdle laufen
# Verschieben und Beute-Abholen über Edge Functions; hier führt der `GameState` die Regeln selbst
# aus (`plan_grid_move`, `plan_boss_loot_claim`).
#
# Erwartete Werte (aus der Config, von Hand): gear_head 2 x 2 Zellen, warlock_ring 1 Zelle. Aktives
# Raster 4 x 6, Lager 12 x 12. Die Starter-Items liegen im Lager bei Spalte 0, Zeile 0.

# Verschieben


func test_moving_an_item_from_the_storage_into_the_active_grid() -> void:
	start_with(character_with_hat_in_the_storage())
	var move := GridMove.create(HAT, GridLayouts.GridName.ACTIVE, GridPlacement.create(2, 2, 0))

	var outcome := game_state.move_grid_item(move)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(GridFixture.describe(game_state.save_data.active_grid), ["hat-1:gear_head@2,2/0"])
	for grid_entry in game_state.save_data.storage_grid:
		assert_ne(grid_entry.instance_id, HAT, "es liegt nicht mehr im Lager")
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_saved_once()


func test_moving_an_item_within_the_storage_does_not_announce_the_stats() -> void:
	start_with(character_with_hat_in_the_storage())
	var move := GridMove.create(HAT, GridLayouts.GridName.STORAGE, GridPlacement.create(8, 4, 1))

	var outcome := game_state.move_grid_item(move)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_signal_not_emitted(game_state, "stats_changed")


func test_moving_to_an_occupied_spot_is_refused() -> void:
	# Die Starter-Items liegen bei 0,0: Der Hut kann dort nicht hin.
	start_with(character_with_hat_in_the_storage())
	var state_before := game_state.save_data
	var move := GridMove.create(HAT, GridLayouts.GridName.STORAGE, GridPlacement.create(0, 0, 0))

	var outcome := game_state.move_grid_item(move)

	assert_rejected_without_effect(outcome, ErrorCodes.GRID_OVERLAP, state_before)


func test_moving_an_unknown_instance_is_refused() -> void:
	start_with(character_with_hat_in_the_storage())
	var state_before := game_state.save_data
	var move := GridMove.create(
		"no-such-instance", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)

	var outcome := game_state.move_grid_item(move)

	assert_rejected_without_effect(outcome, ErrorCodes.GRID_ITEM_NOT_FOUND, state_before)


func test_moving_out_of_the_grid_is_refused() -> void:
	start_with(character_with_hat_in_the_storage())
	var state_before := game_state.save_data
	var move := GridMove.create(HAT, GridLayouts.GridName.ACTIVE, GridPlacement.create(7, 0, 0))

	var outcome := game_state.move_grid_item(move)

	assert_rejected_without_effect(outcome, ErrorCodes.GRID_OUT_OF_BOUNDS, state_before)


# Boss-Beute abholen


func test_claiming_boss_loot_puts_the_item_into_the_storage_with_the_next_loot_id() -> void:
	start_with(SaveData.create_new(game_content))

	var outcome := game_state.claim_boss_loot("warlock", "warlock_helm")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	var claimed_entry: GridItemEntry = game_state.save_data.storage_grid.back()
	assert_eq(claimed_entry.instance_id, "boss-loot-0")
	assert_eq(claimed_entry.item_id, "warlock_helm")
	assert_eq(game_state.save_data.boss_loot_claim_count, 1)


func test_claiming_announces_the_storage_but_not_the_stats() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.claim_boss_loot("warlock", "warlock_helm")

	assert_signal_emit_count(game_state, "grid_changed", 1)
	assert_signal_not_emitted(game_state, "stats_changed")
	assert_saved_once()


func test_two_claims_get_different_ids() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.claim_boss_loot("warlock", "warlock_helm")
	game_state.claim_boss_loot("warlock", "warlock_ring")

	assert_eq(game_state.save_data.storage_grid[-2].instance_id, "boss-loot-0")
	assert_eq(game_state.save_data.storage_grid[-1].instance_id, "boss-loot-1")
	assert_eq(game_state.save_data.boss_loot_claim_count, 2)


func test_claiming_from_an_unknown_boss_is_refused() -> void:
	start_with(SaveData.create_new(game_content))
	var state_before := game_state.save_data

	var outcome := game_state.claim_boss_loot("no_such_boss", "warlock_helm")

	assert_rejected_without_effect(outcome, ErrorCodes.BOSS_LOOT_UNKNOWN_BOSS, state_before)


func test_claiming_an_item_that_does_not_belong_to_the_boss_is_refused() -> void:
	start_with(SaveData.create_new(game_content))
	var state_before := game_state.save_data

	var outcome := game_state.claim_boss_loot("warlock", "gear_head")

	assert_rejected_without_effect(outcome, ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE, state_before)


func test_claiming_with_a_full_storage_keeps_the_counter() -> void:
	var storage_size := game_content.inventory_grid_config.storage_grid_size
	var full_storage: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			full_storage.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	start_with(SaveData.create_new(game_content).with_storage_grid(full_storage))
	var state_before := game_state.save_data

	var outcome := game_state.claim_boss_loot("warlock", "warlock_helm")

	assert_rejected_without_effect(outcome, ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE, state_before)
	assert_eq(game_state.save_data.boss_loot_claim_count, 0)

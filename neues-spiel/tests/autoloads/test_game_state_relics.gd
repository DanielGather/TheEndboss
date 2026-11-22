extends GameStateTestCase

# PRD_Sockel_Praegen 4.5 und 11, Etappe 2: Relikte liegen als Instanz mit Würfen im Lager (Dev-Geber
# mit Wurf), nie im aktiven Raster (Hinweis aufs Prägen), lassen sich zerstören, und ohne Platz
# warten gefundene Relikte, bis wieder Platz ist.


func _find_relic() -> GridItemEntry:
	for grid_entry in game_state.save_data.storage_grid:
		if game_content.get_item(grid_entry.item_id) is RelicItemDef:
			return grid_entry
	return null


func test_the_dev_giver_puts_a_relic_with_its_roll_into_storage() -> void:
	start_with(character_with_inventory({}))

	var outcome := game_state.add_debug_relic("glutsplitter", 0.7)

	assert_true(outcome.is_ok, outcome.message)
	var relic_entry := _find_relic()
	assert_eq([relic_entry.instance_id, relic_entry.item_id], ["relic-0", "glutsplitter"])
	assert_almost_eq(game_state.get_relics().relic_rolls["relic-0"][0], 0.7, 0.0001)
	assert_eq(game_state.get_relics().next_relic_number, 1)
	assert_signal_emitted(game_state, "relics_changed")
	assert_saved_once()


func test_an_unknown_relic_changes_nothing() -> void:
	start_with(character_with_inventory({}))
	var state_before := game_state.save_data

	assert_rejected_without_effect(
		game_state.add_debug_relic("drachenzahn", 0.5), ErrorCodes.SAVE_UNKNOWN_RELIC, state_before
	)


func test_a_relic_cannot_go_into_the_active_grid() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_relic("seherauge", 1.0)
	var move := GridMove.create(
		"relic-0", GridLayouts.GridName.ACTIVE, GridPlacement.create(7, 0, 0)
	)

	var outcome := game_state.check_grid_move(move)

	assert_eq(outcome.code, ErrorCodes.GRID_RELIC_ONLY_MINTED)
	assert_string_contains(outcome.message, "Juwelier")
	var quick := game_state.quick_move_item("relic-0", [] as Array[String])
	assert_eq(quick.code, ErrorCodes.GRID_RELIC_ONLY_MINTED, "Umschalt + Klick")


func test_loading_puts_relics_from_gloves_back_into_the_storage() -> void:
	# PRD Essenzen (Daniel 22.11.2026): Handschuhe tragen keinen Sockel mehr.
	var base := character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create("gloves-1", "copper_gloves", 6, 0, 0))
	var minted: Array[MintedRelic] = [MintedRelic.create("glutsplitter", PackedFloat32Array([0.4]))]
	repository.load_outcome = LoadedSave.create(
		base.with_storage_grid(storage).with_meta_progression(
			base.meta_progression.with_relics(
				RelicHoldings.create_empty().with_sockets("gloves-1", minted)
			)
		)
	)

	game_state.load_game()

	assert_eq(game_state.get_relics().get_sockets("gloves-1").size(), 0)
	assert_eq(game_state.get_relics().pending.size(), 0)
	var relic_entry := _find_relic()
	assert_not_null(relic_entry, "das Relikt liegt im Lager")
	assert_eq(relic_entry.item_id, "glutsplitter")
	assert_eq(repository.saved_documents.size(), 1)


func test_loading_without_unfit_relics_saves_nothing() -> void:
	repository.load_outcome = LoadedSave.create(character_with_inventory({}))

	game_state.load_game()

	assert_eq(repository.saved_documents.size(), 0)


func test_destroying_a_relic_removes_its_rolls() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_relic("magnetstein", 0.5)

	var outcome := game_state.destroy_item("relic-0")

	assert_true(outcome.is_ok, outcome.message)
	assert_null(_find_relic())
	assert_eq(game_state.get_relics().relic_rolls.size(), 0)


func test_waiting_relics_are_placed_once_there_is_room() -> void:
	var pending: Array[MintedRelic] = [
		MintedRelic.create("glutsplitter", PackedFloat32Array([0.4]))
	]
	var base := character_with_inventory({})
	start_with(
		base.with_meta_progression(
			base.meta_progression.with_relics(
				RelicHoldings.create_empty().with_pending(pending as Array[MintedRelic])
			)
		)
	)

	var outcome := game_state.place_pending_relics()

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_relics().pending.size(), 0)
	assert_almost_eq(game_state.get_relics().relic_rolls["relic-0"][0], 0.4, 0.0001)


func test_without_room_found_relics_wait_and_nothing_is_lost() -> void:
	var full := SaveFixture.with_full_storage(SaveData.create_new(game_content), {}, game_content)
	var found: Array[MintedRelic] = [
		MintedRelic.create("glutsplitter", PackedFloat32Array([0.4])),
		MintedRelic.create("seherauge", PackedFloat32Array()),
	]

	var placement := RelicGrant.grant(
		full.holdings, RelicHoldings.create_empty(), found as Array[MintedRelic], game_content
	)

	assert_eq(placement.placed_relic_ids, [] as Array[String])
	assert_eq(placement.waiting_count, 2)
	assert_eq(placement.relics.pending[1].relic_id, "seherauge")


func test_relics_from_a_run_land_in_storage_or_wait_for_room() -> void:
	start_with(character_with_inventory({}))
	game_state.relic_rng.seed = 5

	game_state.collect_dungeon_loot(
		{"glutsplitter": 1, "ingot_copper": 2} as Dictionary[String, int]
	)

	assert_not_null(_find_relic())
	assert_between(game_state.get_relics().relic_rolls["relic-0"][0], 0.0, 1.0)
	var full := SaveFixture.with_full_storage(SaveData.create_new(game_content), {}, game_content)
	start_with(full)
	game_state.collect_dungeon_loot({"seherauge": 1} as Dictionary[String, int])
	assert_eq(game_state.get_relics().pending.size(), 1, "nichts geht verloren")

extends GameStateTestCase

# Neu (PRD Berufungen und Passivbaum 6, Etappe 9): Dev-Werkzeuge der Berufungen. Die Punkte sind
# die Summe der geschafften Boss-Stufen; die Werkzeuge schreiben deshalb echte Siege ohne Bestzeit
# in die Boss-Rekorde (ein Versuch und ein Sieg mehr), nur hebend. „Freischalten“ = Deathknight
# Stufe 1, „+1 Punkt“ = die Stufe, die `VocationNextPoint` nennt (die niedrigste offene, bei
# Gleichstand der erste Boss der Inhalte). Höchstens 6 Punkte.


func test_unlocking_writes_a_first_deathknight_victory() -> void:
	start_with(character_with_inventory({}))

	var outcome := game_state.debug_unlock_vocation()

	assert_true(outcome.is_ok, outcome.message)
	assert_true(game_state.is_vocation_unlocked())
	var record: BossRecord = game_state.save_data.boss_records["deathknight"]
	assert_eq([record.attempts, record.wins, record.highest_cleared_tier], [1, 1, 1])
	assert_false(record.has_best_time(), "ein Dev-Sieg hat keine Bestzeit")
	assert_saved_once()


func test_unlocking_twice_changes_nothing() -> void:
	start_with(
		character_with_inventory({}).with_boss_records(VocationFixture.records({"deathknight": 2}))
	)
	var before := game_state.save_data

	assert_true(game_state.debug_unlock_vocation().is_ok)

	assert_same(game_state.save_data, before)
	assert_not_saved()


func test_each_point_clears_the_next_tier_up_to_the_maximum() -> void:
	start_with(character_with_inventory({}))
	game_state.debug_unlock_vocation()

	for _point in 5:
		assert_true(game_state.debug_add_vocation_point().is_ok)

	assert_eq(VocationAllocation.count_earned_points(game_state.save_data.boss_records), 6)
	assert_eq(game_state.get_available_vocation_points(), 6)
	var before := game_state.save_data
	var outcome := game_state.debug_add_vocation_point()
	assert_eq(outcome.code, ErrorCodes.VOCATION_DEBUG_NO_POINT_LEFT)
	assert_same(game_state.save_data, before)


func test_the_point_goes_to_the_boss_the_window_names_as_next() -> void:
	start_with(
		character_with_inventory({}).with_boss_records(VocationFixture.records({"deathknight": 1}))
	)
	var next_point := VocationNextPoint.find(
		game_state.save_data.boss_records,
		game_content.boss_encounters,
		game_content.meta_progression.vocations,
		game_state.get_open_boss_ids()
	)

	game_state.debug_add_vocation_point()

	var record: BossRecord = game_state.save_data.boss_records[next_point.boss_id]
	assert_eq(record.highest_cleared_tier, next_point.tier)


func test_the_written_records_survive_saving_and_loading() -> void:
	start_with(character_with_inventory({}))
	game_state.debug_unlock_vocation()
	game_state.debug_add_vocation_point()

	var reloaded := SaveData.from_dict(game_state.save_data.to_dict(), game_content)

	assert_true(reloaded.is_ok, reloaded.message)
	var records := (reloaded as LoadedSave).save_data.boss_records
	assert_eq(VocationAllocation.count_earned_points(records), 2)


func test_without_a_game_the_dev_tools_do_nothing() -> void:
	assert_eq(game_state.debug_unlock_vocation().code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(game_state.debug_add_vocation_point().code, ErrorCodes.GAME_STATE_NOT_LOADED)

extends GameStateTestCase

# Neu (PRD Kettenblitz/Pulsschlag 5.3, Etappe 5): Nachreichen der Fertigkeits-Runen beim Laden
# alter Spielstände und nach einem Boss-Kampf über den `GameState`.

const PULSE_ITEM: String = "skill_rune_pulse"


func test_loading_an_old_save_with_a_beaten_deathknight_gives_the_pulse_once() -> void:
	start_with(_with_win(character_with_inventory({}), "deathknight"))

	assert_eq(game_state.save_data.holdings.count_of(PULSE_ITEM), 1)
	assert_true(game_state.save_data.meta_progression.found_item_ids.has(PULSE_ITEM))
	# Ein zweites Laden desselben Stands gibt sie nicht noch einmal.
	var after_first_load := game_state.save_data
	start_with(after_first_load)
	assert_eq(game_state.save_data.holdings.count_of(PULSE_ITEM), 1)
	assert_not_saved()


func test_loading_without_a_victory_changes_and_saves_nothing() -> void:
	repository.load_outcome = LoadedSave.create(character_with_inventory({}))

	game_state.load_game()

	assert_eq(game_state.save_data.holdings.count_of(PULSE_ITEM), 0)
	assert_eq(repository.saved_documents.size(), 0)


func test_after_a_victory_the_grant_places_the_rune_and_saves() -> void:
	start_with(character_with_inventory({}))
	game_state.record_boss_result("deathknight", true, 60000, 1, "0.1.8", 1)
	repository.saved_documents.clear()

	var skill_grant := game_state.grant_owed_skill_runes()

	assert_eq(skill_grant.granted_names, ["Pulsschlag"] as Array[String])
	assert_eq(game_state.save_data.holdings.count_of(PULSE_ITEM), 1)
	assert_saved_once()


func test_a_full_storage_keeps_the_rune_owed_without_marking_it_found() -> void:
	var full := SaveFixture.with_no_room(SaveData.create_new(game_content), game_content)
	repository.load_outcome = LoadedSave.create(_with_win(full, "deathknight"))

	game_state.load_game()

	assert_eq(game_state.save_data.holdings.count_of(PULSE_ITEM), 0)
	assert_false(game_state.save_data.meta_progression.found_item_ids.has(PULSE_ITEM))
	assert_eq(repository.saved_documents.size(), 0)
	assert_eq(game_state.grant_owed_skill_runes().waiting_names, ["Pulsschlag"] as Array[String])


func _with_win(save_data: SaveData, boss_id: String) -> SaveData:
	var records := save_data.boss_records.duplicate()
	records[boss_id] = BossRecord.create(1, 1, 60000, 1, "0.1.8", 1)
	return save_data.with_boss_records(records)

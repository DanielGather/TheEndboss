extends SaveServiceTestCase

# Neu, ohne TS-Vorlage (Beschluss 29): Nach einem Ladefehler speichert der `SaveService` nicht, bis
# der Spieler entschieden hat, auch nicht bei Fokusverlust oder Schließen. Zwei Wege: "Neu anfangen"
# (`start_new_character`: die beschädigte Datei wird als `savegame.corrupt-<Zeit>.json` gesichert,
# nie gelöscht, dann beginnt ein neuer Charakter) und "Beenden" (nichts wird angefasst). Das Sichern
# selbst ist eine Funktion des Repositorys (test_local_file_save_repository_set_aside.gd); die
# Tests hier nehmen die Fälschung `FakeSaveRepository` und prüfen die Reihenfolge und das
# Blockieren.

# Laden und Ladefehler


func test_loading_gives_the_outcome_of_therepository() -> void:
	var outcome := service.load_game(game_content)

	assert_true(outcome.is_ok)
	assert_true((outcome as LoadedSave).is_new_character)
	assert_eq(repository.load_count, 1)
	assert_false(service.is_blocked())


func test_a_loaded_save_is_what_closing_the_window_saves() -> void:
	repository.load_outcome = LoadedSave.create(SaveFixture.rich_save())
	service.load_game(game_content)

	service._notification(NOTIFICATION_WM_CLOSE_REQUEST)

	assert_eq(repository.saved_documents.size(), 1)
	assert_eq(repository.saved_documents[0], SaveFixture.rich_save().to_dict())


func test_a_load_failure_blocks_saving_until_the_player_has_decided() -> void:
	repository.load_outcome = damaged_file_outcome()

	var outcome := service.load_game(game_content)
	service.request_save(SaveFixture.rich_save())

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_FILE_CORRUPT)
	assert_true(service.is_blocked())
	assert_eq(repository.saved_documents.size(), 0, "die beschädigte Datei wird nie überschrieben")


func test_a_blockedservice_saves_neither_on_close_nor_on_focus_loss() -> void:
	repository.load_outcome = damaged_file_outcome()
	service.load_game(game_content)
	service.request_save(SaveFixture.rich_save())

	service._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	service._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_eq(repository.saved_documents.size(), 0)
	assert_eq(repository.set_aside_times.size(), 0, "und fasst die Datei nicht an (Beenden)")


func test_starting_anew_sets_the_damaged_file_aside_and_begins_a_new_character() -> void:
	repository.load_outcome = damaged_file_outcome()
	service.load_game(game_content)

	var outcome := service.start_new_character(game_content, NEW_CHARACTER_TIME)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(repository.set_aside_times, [NEW_CHARACTER_TIME] as Array[int])
	assert_true((outcome as LoadedSave).is_new_character)
	assert_eq(
		(outcome as LoadedSave).save_data.to_dict(), SaveData.create_new(game_content).to_dict()
	)


func test_starting_anew_writes_the_new_character_and_unblocks_saving() -> void:
	repository.load_outcome = damaged_file_outcome()
	service.load_game(game_content)

	service.start_new_character(game_content, NEW_CHARACTER_TIME)
	service.request_save(save_data_with_kills(3))

	assert_false(service.is_blocked())
	assert_eq(repository.saved_documents.size(), 2, "der neue Charakter und der nächste Stand")
	assert_eq(repository.saved_documents[0], SaveData.create_new(game_content).to_dict())
	assert_eq(kills_of(repository.saved_documents[1]), 3)


func test_the_damaged_file_is_set_aside_before_anything_is_written() -> void:
	repository.load_outcome = damaged_file_outcome()
	service.load_game(game_content)
	var order: Array[String] = []
	repository.during_save = func() -> void: order.append("saved")

	service.start_new_character(game_content, NEW_CHARACTER_TIME)

	assert_eq(repository.set_aside_times.size(), 1)
	assert_eq(order, ["saved"] as Array[String])
	assert_eq(repository.saved_documents.size(), 1)


func test_if_setting_the_file_aside_fails_theservice_stays_blocked_and_writes_nothing() -> void:
	repository.load_outcome = damaged_file_outcome()
	repository.set_aside_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "gesperrt")
	service.load_game(game_content)

	var outcome := service.start_new_character(game_content, NEW_CHARACTER_TIME)
	service.request_save(SaveFixture.rich_save())

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_WRITE_FAILED)
	assert_true(service.is_blocked())
	assert_eq(repository.saved_documents.size(), 0)


func test_starting_anew_without_a_load_failure_does_not_touch_the_file() -> void:
	service.load_game(game_content)

	var outcome := service.start_new_character(game_content, NEW_CHARACTER_TIME)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_NO_LOAD_FAILURE)
	assert_eq(repository.set_aside_times.size(), 0)
	assert_eq(repository.saved_documents.size(), 0)


func test_setting_up_a_newrepository_clears_a_block() -> void:
	repository.load_outcome = damaged_file_outcome()
	service.load_game(game_content)
	var otherrepository := FakeSaveRepository.new()

	service.setup(otherrepository)
	service.request_save(SaveFixture.rich_save())

	assert_false(service.is_blocked())
	assert_eq(otherrepository.saved_documents.size(), 1)
	assert_eq(repository.saved_documents.size(), 0)

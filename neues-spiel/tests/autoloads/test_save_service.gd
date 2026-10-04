extends SaveServiceTestCase

# Neu, ohne TS-Vorlage: In TheIdle sichert `persist` im `gameStore.ts` den Spielstand per Netzwerk
# (ein In-Flight-Call, Autosave-Timer, `beforeunload`, `visibilitychange`). Hier ist der
# `SaveService` ein dünner Wrapper über ein `SaveRepository`, das per `setup` hereinkommt (die
# Tests nehmen die Fälschung `FakeSaveRepository`). Er speichert nach jeder Anforderung (`GameState`
# fordert nach jeder Spieleraktion und bei Lauf- oder Kampfende an), bei
# `NOTIFICATION_WM_CLOSE_REQUEST` und bei `NOTIFICATION_APPLICATION_FOCUS_OUT`; es gibt keinen
# Timer (Beschluss 22). Anforderungen während eines laufenden Speicherns werden zusammengefasst:
# danach wird einmal der neueste Stand geschrieben. Diese Datei: Speichern, Schließen, Fokusverlust,
# Scheitern. Laden und Ladefehler: test_save_service_load_failure.gd.
#
# Die Tests erzeugen eigene Instanzen des Autoload-Skripts (ohne Szenenbaum) und rufen
# `_notification` direkt auf; der echte Autoload und der echte Spielstandpfad bleiben unberührt.

# Speichern


func test_a_request_writes_the_save_to_therepository() -> void:
	service.request_save(SaveFixture.rich_save())

	assert_eq(repository.saved_documents.size(), 1)
	assert_eq(repository.saved_documents[0], SaveFixture.rich_save().to_dict())


func test_every_request_writes_once() -> void:
	for kill_count in 3:
		service.request_save(save_data_with_kills(kill_count))

	assert_eq(repository.saved_documents.size(), 3)
	assert_eq(kills_of(repository.saved_documents[2]), 2)


func test_requests_during_a_running_save_are_merged_into_one_more_write_of_the_newest_state(
) -> void:
	repository.during_save = func() -> void:
		if repository.saved_documents.size() == 1:
			service.request_save(save_data_with_kills(2))
			service.request_save(save_data_with_kills(3))
			service.request_save(save_data_with_kills(4))

	service.request_save(save_data_with_kills(1))

	assert_eq(repository.saved_documents.size(), 2, "nicht 4 Schreibvorgänge")
	assert_eq(kills_of(repository.saved_documents[0]), 1)
	assert_eq(kills_of(repository.saved_documents[1]), 4, "der neueste Stand")


func test_a_request_during_a_running_save_does_not_start_a_second_save_at_the_same_time() -> void:
	repository.during_save = func() -> void:
		if repository.saved_documents.size() == 1:
			service.request_save(save_data_with_kills(2))

	service.request_save(save_data_with_kills(1))

	assert_eq(repository.max_saves_in_progress, 1)
	assert_eq(repository.saved_documents.size(), 2)


func test_after_the_merged_write_the_next_request_writes_again() -> void:
	repository.during_save = func() -> void:
		if repository.saved_documents.size() == 1:
			service.request_save(save_data_with_kills(2))
	service.request_save(save_data_with_kills(1))

	service.request_save(save_data_with_kills(5))

	assert_eq(repository.saved_documents.size(), 3)
	assert_eq(kills_of(repository.saved_documents[2]), 5)


# Schließen und Fokusverlust


func test_closing_the_window_saves_the_latest_state() -> void:
	service.request_save(save_data_with_kills(7))
	repository.saved_documents.clear()

	service._notification(NOTIFICATION_WM_CLOSE_REQUEST)

	assert_eq(repository.saved_documents.size(), 1)
	assert_eq(kills_of(repository.saved_documents[0]), 7)


func test_losing_the_focus_saves_the_latest_state() -> void:
	service.request_save(save_data_with_kills(8))
	repository.saved_documents.clear()

	service._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_eq(repository.saved_documents.size(), 1)
	assert_eq(kills_of(repository.saved_documents[0]), 8)


func test_closing_without_any_state_writes_nothing() -> void:
	service._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	service._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_eq(repository.saved_documents.size(), 0)


func test_other_notifications_do_not_save() -> void:
	service.request_save(save_data_with_kills(1))
	repository.saved_documents.clear()

	service._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	service._notification(NOTIFICATION_READY)

	assert_eq(repository.saved_documents.size(), 0)


func test_there_is_no_timer_in_theservice() -> void:
	assert_false(service.is_processing(), "keine _process-Schleife")
	assert_false(service.is_physics_processing())
	assert_eq(service.get_child_count(), 0, "kein Timer-Kind")


# Scheitern


func test_a_failed_save_is_reported_with_the_signal_and_its_code() -> void:
	repository.save_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "Platte voll")
	watch_signals(service)

	service.request_save(SaveFixture.rich_save())

	assert_signal_emitted(service, "save_failed")
	assert_eq(
		get_signal_parameters(service, "save_failed"), [ErrorCodes.SAVE_WRITE_FAILED, "Platte voll"]
	)


func test_a_successful_save_emits_no_failure() -> void:
	watch_signals(service)

	service.request_save(SaveFixture.rich_save())

	assert_signal_not_emitted(service, "save_failed")


func test_after_a_failed_save_the_next_request_is_tried_again() -> void:
	repository.save_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "Platte voll")
	service.request_save(save_data_with_kills(1))
	repository.save_outcome = null
	watch_signals(service)

	service.request_save(save_data_with_kills(2))

	assert_eq(repository.saved_documents.size(), 2)
	assert_signal_not_emitted(service, "save_failed")


func test_a_failure_that_the_merged_write_repaired_is_not_reported() -> void:
	# Das erste Schreiben scheitert, das zusammengefasste zweite gelingt: Der Stand ist gesichert.
	repository.save_outcome = Outcome.failure(ErrorCodes.SAVE_WRITE_FAILED, "kurz weg")
	repository.during_save = func() -> void:
		if repository.saved_documents.size() == 1:
			repository.save_outcome = null
			service.request_save(save_data_with_kills(2))
	watch_signals(service)

	service.request_save(save_data_with_kills(1))

	assert_eq(repository.saved_documents.size(), 2)
	assert_signal_not_emitted(service, "save_failed")

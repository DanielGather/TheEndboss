extends AudioServiceTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 2.5 und 8): Lautstärken, Pegel der Busse und Speichern.

# --- Lautstärken ---


func test_the_volumes_set_the_bus_levels() -> void:
	_start_service()

	_service.apply_settings(AudioSettings.create(0.5, 0.25, 0.75, 1.0))

	assert_almost_eq(
		AudioServer.get_bus_volume_db(_bus_index(AudioBus.Id.MASTER)), linear_to_db(0.5), 0.001
	)
	assert_almost_eq(
		AudioServer.get_bus_volume_db(_bus_index(AudioBus.Id.AMBIENCE)), linear_to_db(0.25), 0.001
	)
	assert_almost_eq(
		AudioServer.get_bus_volume_db(_bus_index(AudioBus.Id.SFX)), linear_to_db(0.75), 0.001
	)
	assert_almost_eq(AudioServer.get_bus_volume_db(_bus_index(AudioBus.Id.UI)), 0.0, 0.001)
	assert_false(AudioServer.is_bus_mute(_bus_index(AudioBus.Id.SFX)))


func test_a_volume_of_zero_mutes_only_that_bus() -> void:
	_start_service()

	_service.apply_settings(AudioSettings.create(1.0, 1.0, 0.0, 1.0))

	assert_true(AudioServer.is_bus_mute(_bus_index(AudioBus.Id.SFX)))
	assert_false(AudioServer.is_bus_mute(_bus_index(AudioBus.Id.UI)))
	assert_false(AudioServer.is_bus_mute(_bus_index(AudioBus.Id.MASTER)))


func test_sound_off_mutes_the_master_bus_and_back() -> void:
	_start_service()

	_service.apply_settings(AudioSettings.create(0.8, 0.6, 0.8, 0.7, true))
	assert_true(AudioServer.is_bus_mute(_bus_index(AudioBus.Id.MASTER)))

	_service.apply_settings(AudioSettings.create(0.8, 0.6, 0.8, 0.7, false))
	assert_false(AudioServer.is_bus_mute(_bus_index(AudioBus.Id.MASTER)))


func test_apply_settings_emits_the_signal_and_get_settings_returns_them() -> void:
	_start_service()
	watch_signals(_service)
	var new_settings := AudioSettings.create(0.3, 0.3, 0.3, 0.3)

	_service.apply_settings(new_settings)

	assert_signal_emitted_with_parameters(_service, "settings_changed", [new_settings])
	assert_eq(_service.get_settings(), new_settings)


func test_without_saved_settings_the_defaults_of_the_config_apply() -> void:
	_config.default_master = 0.4
	_start_service()

	assert_almost_eq(_service.get_settings().master, 0.4, 0.0001)
	assert_almost_eq(_service.get_default_settings().master, 0.4, 0.0001)


func test_saved_settings_of_the_repository_are_taken_over() -> void:
	_repository.audio_settings = AudioSettings.create(0.1, 0.2, 0.3, 0.4, true)
	_start_service()

	assert_eq(_service.get_settings().sfx, 0.3)
	assert_true(_service.get_settings().is_muted)


func test_save_settings_writes_through_the_repository() -> void:
	_start_service()
	_service.apply_settings(AudioSettings.create(0.5, 0.5, 0.5, 0.5))

	var outcome := _service.save_settings()

	assert_true(outcome.is_ok)
	assert_eq(_repository.audio_save_count, 1)
	assert_eq(_repository.audio_settings.master, 0.5)


func test_a_failing_repository_gives_the_failure_and_the_values_stay() -> void:
	_repository.save_audio_outcome = Outcome.failure(ErrorCodes.SETTINGS_WRITE_FAILED, "voll")
	_start_service()
	_service.apply_settings(AudioSettings.create(0.5, 0.5, 0.5, 0.5))

	var outcome := _service.save_settings()

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SETTINGS_WRITE_FAILED)
	assert_eq(_service.get_settings().master, 0.5)


func test_saving_without_a_repository_is_a_success_that_writes_nothing() -> void:
	_service.setup(_config, RandomNumberGenerator.new())

	assert_true(_service.save_settings().is_ok)

extends GutTest

# Neu, ohne TS-Vorlage: `LocalSettingsRepository` merkt die zuletzt gesehene Version in einer
# `ConfigFile`-Datei. Die Tests schreiben in ein Temp-Verzeichnis, nie nach `user://`.

var _test_directory: String


func before_each() -> void:
	_test_directory = OS.get_temp_dir().path_join(
		"theendboss_settings_test_%d_%d" % [Time.get_ticks_usec(), randi()]
	)
	DirAccess.make_dir_recursive_absolute(_test_directory)


func after_each() -> void:
	for file_name in DirAccess.get_files_at(_test_directory):
		DirAccess.remove_absolute(_test_directory.path_join(file_name))
	DirAccess.remove_absolute(_test_directory)


func _settings_path() -> String:
	return _test_directory.path_join("settings.cfg")


func test_a_missing_file_means_no_version() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_eq(repository.load_last_seen_version(), "")


func test_a_saved_version_is_read_back() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	var outcome := repository.save_last_seen_version("0.1.1")

	assert_true(outcome.is_ok)
	assert_eq(repository.load_last_seen_version(), "0.1.1")


func test_a_new_repository_on_the_same_file_reads_the_saved_version() -> void:
	LocalSettingsRepository.new(_settings_path()).save_last_seen_version("0.1.1")

	assert_eq(LocalSettingsRepository.new(_settings_path()).load_last_seen_version(), "0.1.1")


func test_saving_again_replaces_the_version() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())
	repository.save_last_seen_version("0.1.0")

	repository.save_last_seen_version("0.1.1")

	assert_eq(repository.load_last_seen_version(), "0.1.1")


func test_other_keys_of_the_file_survive_saving() -> void:
	var config_file := ConfigFile.new()
	config_file.set_value("audio", "volume", 7)
	config_file.save(_settings_path())

	LocalSettingsRepository.new(_settings_path()).save_last_seen_version("0.1.1")

	var reloaded := ConfigFile.new()
	reloaded.load(_settings_path())
	assert_eq(reloaded.get_value("audio", "volume"), 7)


func test_a_file_without_the_key_means_no_version_and_can_be_extended() -> void:
	# Eine völlig kaputte Datei geht denselben Weg (Laden scheitert, also keine Version); Godot
	# meldet sie dann selbst als Fehler, den `tools/run_tests.ps1` als Skriptfehler zählen würde.
	var file := FileAccess.open(_settings_path(), FileAccess.WRITE)
	file.store_string("; nur ein Kommentar\n[audio]\nvolume=7\n")
	file.close()
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_eq(repository.load_last_seen_version(), "")
	assert_true(repository.save_last_seen_version("0.1.1").is_ok)
	assert_eq(repository.load_last_seen_version(), "0.1.1")


func test_a_path_that_cannot_be_written_is_a_failure_with_a_code() -> void:
	var repository := LocalSettingsRepository.new(_test_directory.path_join("fehlt/settings.cfg"))

	var outcome := repository.save_last_seen_version("0.1.1")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SETTINGS_WRITE_FAILED)


func test_the_real_path_is_in_the_user_directory() -> void:
	assert_eq(LocalSettingsRepository.DEFAULT_SETTINGS_PATH, "user://settings.cfg")


# --- Lautstärken (PRD Sound-System 2.6) ---


func _fallback_settings() -> AudioSettings:
	return AudioSettings.create(0.8, 0.6, 0.8, 0.7)


func test_a_missing_file_means_no_audio_settings() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_null(repository.load_audio_settings(_fallback_settings()))


func test_saved_audio_settings_are_read_back() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	var outcome := repository.save_audio_settings(AudioSettings.create(0.1, 0.2, 0.3, 0.4, true))

	assert_true(outcome.is_ok)
	var restored := repository.load_audio_settings(_fallback_settings())
	assert_eq(restored.master, 0.1)
	assert_eq(restored.ambience, 0.2)
	assert_eq(restored.sfx, 0.3)
	assert_eq(restored.ui, 0.4)
	assert_true(restored.is_muted)


func test_a_new_repository_on_the_same_file_reads_the_saved_audio_settings() -> void:
	LocalSettingsRepository.new(_settings_path()).save_audio_settings(
		AudioSettings.create(0.5, 0.5, 0.5, 0.5)
	)

	var restored := LocalSettingsRepository.new(_settings_path()).load_audio_settings(
		_fallback_settings()
	)

	assert_eq(restored.master, 0.5)


func test_saving_audio_settings_keeps_the_patch_notes_version() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())
	repository.save_last_seen_version("0.1.7")

	repository.save_audio_settings(AudioSettings.create(0.5, 0.5, 0.5, 0.5))

	assert_eq(repository.load_last_seen_version(), "0.1.7")


func test_saving_the_version_keeps_the_audio_settings() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())
	repository.save_audio_settings(AudioSettings.create(0.5, 0.4, 0.3, 0.2))

	repository.save_last_seen_version("0.1.7")

	assert_eq(repository.load_audio_settings(_fallback_settings()).sfx, 0.3)


func test_saving_audio_settings_again_replaces_them() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())
	repository.save_audio_settings(AudioSettings.create(0.5, 0.5, 0.5, 0.5))

	repository.save_audio_settings(AudioSettings.create(0.9, 0.5, 0.5, 0.5))

	assert_eq(repository.load_audio_settings(_fallback_settings()).master, 0.9)


func test_unreadable_audio_values_become_the_fallback() -> void:
	var config_file := ConfigFile.new()
	config_file.set_value("audio", "master", "laut")
	config_file.set_value("audio", "sfx", 0.25)
	config_file.save(_settings_path())

	var restored := LocalSettingsRepository.new(_settings_path()).load_audio_settings(
		_fallback_settings()
	)

	assert_eq(restored.master, 0.8)
	assert_eq(restored.sfx, 0.25)
	assert_eq(restored.ambience, 0.6)


func test_a_file_with_other_audio_keys_only_means_no_audio_settings() -> void:
	var config_file := ConfigFile.new()
	config_file.set_value("audio", "volume", 7)
	config_file.save(_settings_path())

	assert_null(
		LocalSettingsRepository.new(_settings_path()).load_audio_settings(_fallback_settings())
	)


func test_an_audio_path_that_cannot_be_written_is_a_failure_with_a_code() -> void:
	var repository := LocalSettingsRepository.new(_test_directory.path_join("fehlt/settings.cfg"))

	var outcome := repository.save_audio_settings(AudioSettings.create(0.5, 0.5, 0.5, 0.5))

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SETTINGS_WRITE_FAILED)

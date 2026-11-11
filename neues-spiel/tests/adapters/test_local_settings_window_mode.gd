extends GutTest

# Neu (PRD Inventar 3.4), zu test_local_settings_repository.gd: `LocalSettingsRepository` merkt die
# Öffnen-Art der Fenster (Sektion "inventory"). Die Tests schreiben in ein Temp-Verzeichnis.

var _test_directory: String


func before_each() -> void:
	_test_directory = OS.get_temp_dir().path_join(
		"theendboss_window_mode_test_%d_%d" % [Time.get_ticks_usec(), randi()]
	)
	DirAccess.make_dir_recursive_absolute(_test_directory)


func after_each() -> void:
	for file_name in DirAccess.get_files_at(_test_directory):
		DirAccess.remove_absolute(_test_directory.path_join(file_name))
	DirAccess.remove_absolute(_test_directory)


func _settings_path() -> String:
	return _test_directory.path_join("settings.cfg")


func test_a_missing_file_gives_the_fallback_window_open_mode() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_eq(
		repository.load_window_open_mode(WindowOpenMode.Mode.SIDEBAR), WindowOpenMode.Mode.SIDEBAR
	)


func test_the_window_open_mode_is_saved_and_read_back() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	var outcome := repository.save_window_open_mode(WindowOpenMode.Mode.SIDEBAR)

	assert_true(outcome.is_ok)
	var reopened := LocalSettingsRepository.new(_settings_path())
	assert_eq(
		reopened.load_window_open_mode(WindowOpenMode.Mode.FLOATING), WindowOpenMode.Mode.SIDEBAR
	)


func test_saving_the_window_open_mode_keeps_the_seen_version() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())
	repository.save_last_seen_version("0.1.7")

	repository.save_window_open_mode(WindowOpenMode.Mode.SIDEBAR)

	assert_eq(repository.load_last_seen_version(), "0.1.7")


func test_an_unreadable_window_open_mode_gives_the_fallback() -> void:
	var config_file := ConfigFile.new()
	config_file.set_value("inventory", "window_open_mode", "sideways")
	config_file.save(_settings_path())
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_eq(
		repository.load_window_open_mode(WindowOpenMode.Mode.FLOATING), WindowOpenMode.Mode.FLOATING
	)

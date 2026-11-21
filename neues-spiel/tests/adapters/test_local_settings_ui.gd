extends GutTest

# Neu (PRD UI-Überarbeitung 3), zu test_local_settings_repository.gd: `LocalSettingsRepository`
# merkt die UI-Größe (Sektion "interface"). Die Tests schreiben in ein Temp-Verzeichnis.

var _test_directory: String


func before_each() -> void:
	_test_directory = OS.get_temp_dir().path_join(
		"theendboss_ui_settings_test_%d_%d" % [Time.get_ticks_usec(), randi()]
	)
	DirAccess.make_dir_recursive_absolute(_test_directory)


func after_each() -> void:
	for file_name in DirAccess.get_files_at(_test_directory):
		DirAccess.remove_absolute(_test_directory.path_join(file_name))
	DirAccess.remove_absolute(_test_directory)


func _settings_path() -> String:
	return _test_directory.path_join("settings.cfg")


func _config() -> InterfaceConfig:
	return InterfaceConfig.new()


func test_a_missing_file_means_no_saved_ui_settings() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_null(repository.load_ui_settings(_config()))


func test_the_ui_settings_are_saved_and_read_back() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	var outcome := repository.save_ui_settings(UiSettings.create(115, _config()))

	assert_true(outcome.is_ok)
	var reopened := LocalSettingsRepository.new(_settings_path())
	assert_eq(reopened.load_ui_settings(_config()).scale_percent, 115)


func test_saving_the_ui_settings_keeps_the_seen_version() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())
	repository.save_last_seen_version("0.1.7")

	repository.save_ui_settings(UiSettings.create(90, _config()))

	assert_eq(repository.load_last_seen_version(), "0.1.7")


func test_a_file_without_the_interface_section_means_no_saved_ui_settings() -> void:
	LocalSettingsRepository.new(_settings_path()).save_last_seen_version("0.1.7")

	assert_null(LocalSettingsRepository.new(_settings_path()).load_ui_settings(_config()))


func test_an_unreadable_ui_size_becomes_the_default() -> void:
	var config_file := ConfigFile.new()
	config_file.set_value("interface", "scale_percent", "riesig")
	config_file.save(_settings_path())
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_eq(repository.load_ui_settings(_config()).scale_percent, _config().default_percent)


func test_reduce_motion_is_saved_and_read_back() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	repository.save_ui_settings(UiSettings.create(95, _config(), true))

	var reloaded := LocalSettingsRepository.new(_settings_path()).load_ui_settings(_config())
	assert_true(reloaded.reduce_motion)
	assert_eq(reloaded.scale_percent, 95)

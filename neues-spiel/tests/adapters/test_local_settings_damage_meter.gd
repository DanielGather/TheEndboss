extends GutTest

# Neu (PRD Damage-Meter A5, Etappe 5), zu test_local_settings_repository.gd:
# `LocalSettingsRepository` merkt Sichtbarkeit und Lage des Live-Meters (Sektion "damage_meter"),
# nicht im Spielstand. Die Tests schreiben in ein Temp-Verzeichnis.

var _test_directory: String


func before_each() -> void:
	_test_directory = OS.get_temp_dir().path_join(
		"theendboss_meter_settings_test_%d_%d" % [Time.get_ticks_usec(), randi()]
	)
	DirAccess.make_dir_recursive_absolute(_test_directory)


func after_each() -> void:
	for file_name in DirAccess.get_files_at(_test_directory):
		DirAccess.remove_absolute(_test_directory.path_join(file_name))
	DirAccess.remove_absolute(_test_directory)


func _settings_path() -> String:
	return _test_directory.path_join("settings.cfg")


func test_a_missing_file_means_no_saved_meter_settings() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	assert_null(repository.load_damage_meter_settings(DamageMeterConfig.new()))


func test_the_meter_settings_are_saved_and_read_back() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())

	var outcome := repository.save_damage_meter_settings(
		DamageMeterSettings.create(false, Vector2(0.25, 0.5))
	)

	assert_true(outcome.is_ok)
	var read_back := LocalSettingsRepository.new(_settings_path()).load_damage_meter_settings(
		DamageMeterConfig.new()
	)
	assert_false(read_back.is_shown)
	assert_almost_eq(read_back.anchor.x, 0.25, 0.0001)
	assert_almost_eq(read_back.anchor.y, 0.5, 0.0001)


func test_saving_the_meter_settings_keeps_the_other_settings() -> void:
	var repository := LocalSettingsRepository.new(_settings_path())
	repository.save_last_seen_version("0.1.7")
	repository.save_ui_settings(UiSettings.create(90, InterfaceConfig.new()))

	repository.save_damage_meter_settings(DamageMeterSettings.create(true, Vector2.ZERO))

	assert_eq(repository.load_last_seen_version(), "0.1.7")
	assert_eq(repository.load_ui_settings(InterfaceConfig.new()).scale_percent, 90)


func test_an_old_file_without_the_meter_section_means_no_saved_meter_settings() -> void:
	LocalSettingsRepository.new(_settings_path()).save_ui_settings(
		UiSettings.create(110, InterfaceConfig.new())
	)

	assert_null(
		LocalSettingsRepository.new(_settings_path()).load_damage_meter_settings(
			DamageMeterConfig.new()
		)
	)

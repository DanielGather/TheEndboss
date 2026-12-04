extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): „Blitzen verringern“ (Barrierefreiheit) gehört zu
# den Einstellungen der Darstellung (`UiSettings`), wie „Animationen reduzieren“. Ein fehlender oder
# kaputter Wert in der Datei wird zum Standard der Config, die anderen Einstellungen bleiben.


func _config() -> InterfaceConfig:
	return InterfaceConfig.new()


func test_without_a_value_flashing_is_not_reduced() -> void:
	assert_false(UiSettings.create(100, _config()).reduce_flashing)
	assert_false(_config().create_default_settings().reduce_flashing)


func test_reduce_flashing_survives_a_round_trip() -> void:
	var settings := UiSettings.create(110, _config(), true, true)

	var reloaded := UiSettings.from_dict(settings.to_dict(), _config())

	assert_true(reloaded.reduce_flashing)
	assert_true(reloaded.reduce_motion)
	assert_eq(reloaded.scale_percent, 110)


func test_a_missing_or_broken_value_becomes_the_default() -> void:
	var config := _config()
	config.default_reduce_flashing = true

	assert_true(UiSettings.from_dict({}, config).reduce_flashing)
	assert_true(UiSettings.from_dict({"reduce_flashing": "ja"}, config).reduce_flashing)
	assert_false(UiSettings.from_dict({"reduce_flashing": false}, config).reduce_flashing)


func test_changing_one_setting_keeps_the_others() -> void:
	var settings := UiSettings.create(110, _config(), true, true)

	assert_true(settings.with_scale_percent(90, _config()).reduce_flashing)
	assert_true(settings.with_reduce_motion(false).reduce_flashing)
	var flashing_off := settings.with_reduce_flashing(false)
	assert_false(flashing_off.reduce_flashing)
	assert_true(flashing_off.reduce_motion)
	assert_eq(flashing_off.scale_percent, 110)


func test_the_device_file_keeps_reduce_flashing() -> void:
	var path := OS.get_temp_dir().path_join("theendboss_flashing_%d.cfg" % Time.get_ticks_usec())
	var repository := LocalSettingsRepository.new(path)

	repository.save_ui_settings(UiSettings.create(95, _config(), false, true))

	var reloaded := LocalSettingsRepository.new(path).load_ui_settings(_config())
	DirAccess.remove_absolute(path)
	assert_true(reloaded.reduce_flashing)
	assert_false(reloaded.reduce_motion)

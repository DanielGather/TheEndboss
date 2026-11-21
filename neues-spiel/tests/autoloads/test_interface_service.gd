extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung 3): Der `InterfaceService` hält die UI-Größe,
# übernimmt die gespeicherte und schreibt über das `SettingsRepository`. Das Fenster berührt er
# nicht (das tut die Hauptszene über den `DisplayAdapter`). Eigene Instanz, eigene Config,
# Fälschung als Repository.

const InterfaceServiceScript = preload("res://src/autoloads/interface_service.gd")

var _service: InterfaceServiceScript
var _config: InterfaceConfig
var _repository: FakeSettingsRepository


func before_each() -> void:
	_config = InterfaceConfig.new()
	_config.base_content_scale = 0.8
	_config.default_percent = 100
	_repository = FakeSettingsRepository.new()
	_service = InterfaceServiceScript.new()
	add_child_autofree(_service)
	_service.setup(_config)


func test_after_setup_the_default_ui_size_applies() -> void:
	assert_eq(_service.get_settings().scale_percent, 100)
	assert_almost_eq(_service.get_content_scale(), 0.8, 0.0001)


func test_saved_settings_of_the_repository_are_taken_over() -> void:
	_repository.ui_settings = UiSettings.create(125, _config)

	_service.use_settings_repository(_repository)

	assert_eq(_service.get_settings().scale_percent, 125)
	assert_almost_eq(_service.get_content_scale(), 1.0, 0.0001)


func test_without_saved_settings_the_current_size_stays() -> void:
	_service.apply_settings(UiSettings.create(90, _config))

	_service.use_settings_repository(_repository)

	assert_eq(_service.get_settings().scale_percent, 90)


func test_apply_settings_emits_the_signal_and_get_settings_returns_them() -> void:
	watch_signals(_service)
	var new_settings := UiSettings.create(110, _config)

	_service.apply_settings(new_settings)

	assert_signal_emitted_with_parameters(_service, "settings_changed", [new_settings])
	assert_eq(_service.get_settings(), new_settings)


func test_the_default_settings_come_from_the_config() -> void:
	_config.default_percent = 85

	assert_eq(_service.get_default_settings().scale_percent, 85)


func test_save_settings_writes_through_the_repository() -> void:
	_service.use_settings_repository(_repository)
	_service.apply_settings(UiSettings.create(80, _config))

	var outcome := _service.save_settings()

	assert_true(outcome.is_ok)
	assert_eq(_repository.ui_save_count, 1)
	assert_eq(_repository.ui_settings.scale_percent, 80)


func test_without_a_repository_saving_succeeds_without_writing() -> void:
	assert_true(_service.save_settings().is_ok)
	assert_eq(_repository.ui_save_count, 0)


func test_a_failing_save_returns_the_failure() -> void:
	_repository.save_ui_outcome = Outcome.failure(ErrorCodes.SETTINGS_WRITE_FAILED, "voll")
	_service.use_settings_repository(_repository)

	var outcome := _service.save_settings()

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SETTINGS_WRITE_FAILED)


func test_setup_forgets_the_repository_and_the_settings() -> void:
	_repository.ui_settings = UiSettings.create(125, _config)
	_service.use_settings_repository(_repository)

	_service.setup(_config)
	_service.save_settings()

	assert_eq(_service.get_settings().scale_percent, 100)
	assert_eq(_repository.ui_save_count, 0)


func test_reduced_motion_follows_the_settings() -> void:
	assert_false(_service.is_motion_reduced())

	_service.apply_settings(UiSettings.create(100, _config, true))

	assert_true(_service.is_motion_reduced())


func test_the_motion_comes_from_the_config() -> void:
	_config.motion = UiMotionConfig.new()

	assert_eq(_service.get_motion(), _config.motion)

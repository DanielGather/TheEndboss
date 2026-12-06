extends GutTest

# Neu (PRD Damage-Meter A5, Etappe 5): Der `InterfaceService` hält Sichtbarkeit und Lage des
# Live-Meters, liest sie einmal aus dem `SettingsRepository` (sonst der Standard der Config),
# meldet jede Änderung mit `damage_meter_settings_changed` und speichert sie sofort. Eigene
# Instanz, Fälschung als Repository.

const InterfaceServiceScript = preload("res://src/autoloads/interface_service.gd")

var _service: InterfaceServiceScript
var _repository: FakeSettingsRepository
var _meter_config: DamageMeterConfig


func before_each() -> void:
	_repository = FakeSettingsRepository.new()
	_meter_config = DamageMeterConfig.new()
	_meter_config.default_visible = true
	_meter_config.default_anchor = Vector2(1.0, 0.0)
	_service = InterfaceServiceScript.new()
	add_child_autofree(_service)
	_service.setup(InterfaceConfig.new())


func test_without_saved_settings_the_default_of_the_config_applies() -> void:
	_service.use_settings_repository(_repository)

	var settings := _service.get_damage_meter_settings(_meter_config)

	assert_true(settings.is_shown)
	assert_eq(settings.anchor, Vector2(1.0, 0.0))


func test_saved_settings_of_the_repository_are_taken_over() -> void:
	_repository.damage_meter_settings = DamageMeterSettings.create(false, Vector2(0.1, 0.6))
	_service.use_settings_repository(_repository)

	var settings := _service.get_damage_meter_settings(_meter_config)

	assert_false(settings.is_shown)
	assert_eq(settings.anchor, Vector2(0.1, 0.6))


func test_apply_emits_the_signal_and_saves_at_once() -> void:
	_service.use_settings_repository(_repository)
	watch_signals(_service)
	var hidden := DamageMeterSettings.create(false, Vector2(0.5, 0.5))

	var outcome := _service.apply_damage_meter_settings(hidden)

	assert_true(outcome.is_ok)
	assert_signal_emitted_with_parameters(_service, "damage_meter_settings_changed", [hidden])
	assert_eq(_service.get_damage_meter_settings(_meter_config), hidden)
	assert_eq(_repository.damage_meter_settings, hidden)


func test_a_failing_save_returns_the_failure_and_the_settings_still_apply() -> void:
	_service.use_settings_repository(_repository)
	_repository.save_damage_meter_outcome = Outcome.failure(
		ErrorCodes.SETTINGS_WRITE_FAILED, "voll"
	)
	var hidden := DamageMeterSettings.create(false, Vector2.ZERO)

	var outcome := _service.apply_damage_meter_settings(hidden)

	assert_eq(outcome.code, ErrorCodes.SETTINGS_WRITE_FAILED)
	assert_eq(_service.get_damage_meter_settings(_meter_config), hidden)


func test_a_changed_ui_size_keeps_the_meter_settings() -> void:
	var moved := DamageMeterSettings.create(true, Vector2(0.3, 0.7))
	_service.apply_damage_meter_settings(moved)

	_service.apply_settings(UiSettings.create(120, InterfaceConfig.new()))

	assert_eq(_service.get_damage_meter_settings(_meter_config), moved)


func test_setup_forgets_the_meter_settings() -> void:
	_service.apply_damage_meter_settings(DamageMeterSettings.create(false, Vector2.ZERO))

	_service.setup(InterfaceConfig.new())

	assert_true(_service.get_damage_meter_settings(_meter_config).is_shown)

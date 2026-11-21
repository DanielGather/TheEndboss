extends MainTestCase

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung 3): Die Hauptszene verdrahtet das
# `SettingsRepository` mit dem `InterfaceService` und wendet den Maßstab der UI-Größe über den
# `DisplayAdapter` auf ihr Fenster an: beim Start und bei jeder Änderung (auch aus dem Pausenmenü
# eines Kampfes). Die Tests sehen nur die Fälschung (`MainScreen.default_display_adapter`), der
# Maßstab des Testlaufs bleibt unberührt.


func _fake_display() -> FakeDisplayAdapter:
	return MainScreen.default_display_adapter as FakeDisplayAdapter


func test_at_the_start_the_default_ui_size_is_applied() -> void:
	var main := build_main()

	assert_eq(main.display_adapter, MainScreen.default_display_adapter)
	assert_eq(_fake_display().applied_content_scales.size(), 1)
	assert_almost_eq(
		_fake_display().applied_content_scales[0], InterfaceService.get_content_scale(), 0.0001
	)
	assert_eq(
		InterfaceService.get_settings().scale_percent,
		InterfaceService.interface_config.default_percent
	)


func test_a_saved_ui_size_applies_at_the_start() -> void:
	var fake_repository := MainScreen.default_settings_repository as FakeSettingsRepository
	fake_repository.ui_settings = UiSettings.create(125, InterfaceService.interface_config)

	build_main()

	var expected_scale := InterfaceService.interface_config.compute_content_scale(125)
	assert_almost_eq(_fake_display().applied_content_scales.back(), expected_scale, 0.0001)


func test_a_change_of_the_ui_size_is_applied_at_once() -> void:
	build_main()

	InterfaceService.apply_settings(UiSettings.create(90, InterfaceService.interface_config))

	var expected_scale := InterfaceService.interface_config.compute_content_scale(90)
	assert_almost_eq(_fake_display().applied_content_scales.back(), expected_scale, 0.0001)


func test_the_scale_goes_to_the_window_of_the_main_scene() -> void:
	var main := build_main()

	assert_eq(_fake_display().last_window, main.get_window())

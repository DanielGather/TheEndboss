extends MainTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Die Navigation löst den Ton des Eintrags aus und
# wählt das Ambiente des Panels; schließt eine Vollbild-Szene, kommt das Ambiente des Panels
# zurück.

const REGISTRY_PATH: String = "res://src/features/main/feature_registry.tres"


func after_each() -> void:
	AudioTestHelper.restore()


func _ambience_of(feature: FeatureFlags.Feature) -> AmbienceScene.Id:
	return (load(REGISTRY_PATH) as FeatureRegistry).get_entry(feature).ambience_scene


func test_a_navigation_click_plays_the_select_sound_of_the_entry() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.UI_CONFIRM])
	var main := build_main()

	nav_buttons(main)[1].pressed.emit()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_CONFIRM), 1)


func test_building_the_navigation_plays_no_sound() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.UI_CONFIRM])

	build_main()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_CONFIRM), 0)


func test_the_first_panel_starts_the_workshop_ambience() -> void:
	AudioTestHelper.install_probe([])

	build_main()

	assert_eq(AudioService.get_current_ambience_scene(), AmbienceScene.Id.WORKSHOP)


func test_the_workshop_screens_name_the_workshop_ambience() -> void:
	assert_eq(_ambience_of(FeatureFlags.Feature.SMELTING), AmbienceScene.Id.WORKSHOP)
	assert_eq(_ambience_of(FeatureFlags.Feature.SMITHING), AmbienceScene.Id.WORKSHOP)
	assert_eq(_ambience_of(FeatureFlags.Feature.CHARACTER), AmbienceScene.Id.WORKSHOP)
	assert_eq(_ambience_of(FeatureFlags.Feature.PROFILE), AmbienceScene.Id.WORKSHOP)


func test_the_jeweler_has_its_own_ambience() -> void:
	assert_eq(_ambience_of(FeatureFlags.Feature.JEWELCRAFTING), AmbienceScene.Id.JEWELER)


func test_the_character_screen_plays_the_inventory_sound() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry

	assert_eq(
		registry.get_entry(FeatureFlags.Feature.CHARACTER).select_sound,
		SoundEvent.Id.UI_INVENTORY_OPEN
	)

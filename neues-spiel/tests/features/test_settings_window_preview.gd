extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 3): Beim Bewegen von "Effekte" und "Oberfläche" erklingt
# ein Probeton (höchstens alle `preview_min_interval_ms`), bei "Gesamt" und "Ambiente" nicht. Das
# Öffnen und Schließen des Fensters macht `UI_POP`.

const WindowScene = preload("res://src/features/settings/settings_window.tscn")

var _fake_repository: FakeSettingsRepository
var _window: SettingsWindow


func before_each() -> void:
	_fake_repository = FakeSettingsRepository.new()
	AudioTestHelper.install_probe([SoundEvent.Id.LEVEL_UP, SoundEvent.Id.UI_POP])
	AudioService.use_settings_repository(_fake_repository)
	_window = add_child_autofree(WindowScene.instantiate()) as SettingsWindow
	_window.open()
	# Das Öffnen hat selbst ein `UI_POP` gespielt: Die Stimmen daraus zählen hier nicht.
	AudioTestHelper.install_probe([SoundEvent.Id.LEVEL_UP, SoundEvent.Id.UI_POP])


func after_each() -> void:
	AudioTestHelper.restore()


func test_moving_the_effects_slider_plays_the_effect_preview() -> void:
	_window.get_slider(AudioBus.Id.SFX).value = 50.0

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEVEL_UP), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_POP), 0)


func test_moving_the_interface_slider_plays_a_pop() -> void:
	_window.get_slider(AudioBus.Id.UI).value = 50.0

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_POP), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEVEL_UP), 0)


func test_the_master_and_ambience_sliders_play_no_preview() -> void:
	_window.get_slider(AudioBus.Id.MASTER).value = 50.0
	_window.get_slider(AudioBus.Id.AMBIENCE).value = 50.0

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEVEL_UP), 0)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_POP), 0)


func test_quick_changes_play_the_preview_only_once() -> void:
	_window.get_slider(AudioBus.Id.SFX).value = 50.0
	_window.get_slider(AudioBus.Id.SFX).value = 55.0
	_window.get_slider(AudioBus.Id.SFX).value = 60.0

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.LEVEL_UP), 1)


func test_opening_and_closing_play_a_pop() -> void:
	_window.close()
	_window.open()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_POP), 2)

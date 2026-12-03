extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 3, Regel 8): Die echte `settings_ui_config.tres` lädt und
# ist gültig; Fehlfälle erzeugen je eine Meldung.

const CONFIG_PATH: String = "res://src/config/settings_ui_config.tres"


func test_the_config_file_loads_and_is_valid() -> void:
	var config := load(CONFIG_PATH) as SettingsUiConfig

	assert_not_null(config)
	assert_eq(config.validate(), [])


func test_the_texts_are_german() -> void:
	var config := load(CONFIG_PATH) as SettingsUiConfig

	assert_eq(config.title, "Einstellungen")
	assert_eq(config.audio_section_title, "Ton")
	assert_eq(config.muted_label, "Ton aus")
	assert_eq(config.get_bus_label(AudioBus.Id.MASTER), "Gesamt")
	assert_eq(config.get_bus_label(AudioBus.Id.AMBIENCE), "Ambiente")
	assert_eq(config.get_bus_label(AudioBus.Id.SFX), "Effekte")
	assert_eq(config.get_bus_label(AudioBus.Id.UI), "Oberfläche")
	assert_eq(config.display_section_title, "Darstellung")
	assert_eq(config.ui_scale_label, "UI-Größe")
	assert_eq(config.reduce_motion_label, "Animationen reduzieren")
	assert_eq(config.controls_section_title, "Steuerung")
	assert_eq(config.defaults_confirm_button, "Zurücksetzen")
	assert_eq(config.defaults_cancel_button, "Abbrechen")


# Neu (PRD GUI-Untermenüs P17): Die Rückfrage zu „Standard“ und der Verweis der Steuerung sind
# Pflichttexte.
func test_an_empty_defaults_question_gives_one_message() -> void:
	var config := SettingsUiConfig.new()
	config.defaults_question = ""

	assert_eq(config.validate().size(), 1)


func test_an_empty_controls_hint_gives_one_message() -> void:
	var config := SettingsUiConfig.new()
	config.controls_hint = ""

	assert_eq(config.validate().size(), 1)


func test_the_steps_are_five_percent() -> void:
	assert_eq((load(CONFIG_PATH) as SettingsUiConfig).step_percent, 5)


func test_a_percent_format_without_its_placeholder_gives_one_message() -> void:
	var config := SettingsUiConfig.new()
	config.percent_format = "Prozent"

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "percent_format")


func test_an_empty_text_gives_one_message() -> void:
	var config := SettingsUiConfig.new()
	config.close_button = ""

	assert_eq(config.validate().size(), 1)


func test_a_step_of_zero_gives_one_message() -> void:
	var config := SettingsUiConfig.new()
	config.step_percent = 0

	assert_eq(config.validate().size(), 1)


func test_a_slider_width_of_zero_gives_one_message() -> void:
	var config := SettingsUiConfig.new()
	config.slider_width_px = 0

	assert_eq(config.validate().size(), 1)


func test_a_negative_preview_interval_gives_one_message() -> void:
	var config := SettingsUiConfig.new()
	config.preview_min_interval_ms = -1

	assert_eq(config.validate().size(), 1)

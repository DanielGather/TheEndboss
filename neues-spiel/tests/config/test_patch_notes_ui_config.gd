extends GutTest

# Neu, ohne TS-Vorlage (Regel 8): Der Config-Test lädt alle `.tres` der Klasse und ruft `validate()`
# auf, dazu die Ablehnungsfälle.

const CONFIG_DIRECTORY: String = "res://src/config"


func test_all_patch_notes_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, PatchNotesUiConfig)

	assert_gt(all_configs.size(), 0, "Keine PatchNotesUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as PatchNotesUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_defaults_are_valid() -> void:
	assert_eq(PatchNotesUiConfig.new().validate(), [] as Array[String])


func test_the_title_for_an_update_names_the_version() -> void:
	var config := PatchNotesUiConfig.new()

	assert_eq(config.update_title_format.format({"version": "0.1.1"}), "Neu in Version 0.1.1")


func test_an_empty_text_is_rejected() -> void:
	for property_name: String in ["all_title", "open_button", "close_button", "empty_text"]:
		var config := PatchNotesUiConfig.new()
		config.set(property_name, "")

		assert_string_contains(" ".join(config.validate()), property_name)


func test_a_template_without_its_placeholder_is_rejected() -> void:
	var config := PatchNotesUiConfig.new()
	config.update_title_format = "Neu"
	config.entry_heading_format = "Version {version}"
	config.newest_heading_format = "Neueste Version"

	var problems := " ".join(config.validate())
	assert_string_contains(problems, "{version}")
	assert_string_contains(problems, "{date}")
	assert_string_contains(problems, "{heading}")


func test_sizes_of_zero_or_less_are_rejected() -> void:
	for property_name: String in [
		"text_width_px", "text_height_px", "heading_font_size_px", "scroll_step_px"
	]:
		var config := PatchNotesUiConfig.new()
		config.set(property_name, 0)

		assert_string_contains(" ".join(config.validate()), property_name)


# PRD GUI-Untermenüs P18: Die neueste Version trägt ihre Überschrift mit Zusatz.
func test_the_newest_heading_keeps_the_heading_and_marks_it() -> void:
	var config := PatchNotesUiConfig.new()

	assert_eq(
		config.newest_heading_format.format({"heading": "Version 0.1.8"}),
		"Version 0.1.8 · Neueste Version"
	)

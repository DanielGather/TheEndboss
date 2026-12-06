extends GutTest

# Die Config des Auswertungsfensters (PRD Damage-Meter A6, Etappe 6; Regel 8): Alle `.tres` laden
# und sind gültig; jede Spalte hat Überschrift, Erklärung und Breite; fehlende Texte, Platzhalter
# und Symbole meldet `validate()`.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/damage_meter/damage_report_ui_config.tres"


func _config() -> DamageReportUiConfig:
	return (load(CONFIG_PATH) as DamageReportUiConfig).duplicate(true) as DamageReportUiConfig


func _problems_of(config: DamageReportUiConfig) -> String:
	return " ".join(config.validate())


func test_all_damage_report_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DamageReportUiConfig)

	assert_gt(all_configs.size(), 0, "Keine DamageReportUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as DamageReportUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_table_has_the_columns_of_the_prd_and_sorts_by_dps() -> void:
	var config := _config()

	assert_eq(DamageReportUiConfig.ALL_COLUMNS.size(), 13, "Name und zwölf Werte (PRD A6)")
	assert_eq(config.default_sort_column, DamageReportUiConfig.COLUMN_DPS, "Standard: DPS")


func test_every_column_needs_text_tooltip_and_width() -> void:
	var config := _config()
	config.column_texts.erase(DamageReportUiConfig.COLUMN_KILLS)
	config.column_tooltips[DamageReportUiConfig.COLUMN_SHARE] = " "
	config.column_widths_px[DamageReportUiConfig.COLUMN_AVERAGE] = 0.0

	var problems := _problems_of(config)
	assert_string_contains(problems, "column_texts")
	assert_string_contains(problems, "column_tooltips")
	assert_string_contains(problems, "column_widths_px")


func test_the_default_sort_column_must_be_a_column() -> void:
	var config := _config()
	config.default_sort_column = &"unknown"

	assert_string_contains(_problems_of(config), "default_sort_column")


func test_stage_formats_need_their_placeholders() -> void:
	var config := _config()
	config.stage_format = "Stufe"
	config.stage_transformation_format = "Stufe {level}"
	config.chart_hover_smoothing_format = "Mittel"

	var problems := _problems_of(config)
	assert_string_contains(problems, "stage_format")
	assert_string_contains(problems, "{transformation}")
	assert_string_contains(problems, "chart_hover_smoothing_format")


func test_texts_icons_and_widths_must_not_be_missing() -> void:
	var config := _config()
	config.title = ""
	config.heal_empty_text = " "
	config.expanded_icon = null
	config.part_indent_px = 0.0

	var problems := _problems_of(config)
	assert_string_contains(problems, "title")
	assert_string_contains(problems, "heal_empty_text")
	assert_string_contains(problems, "expanded_icon")
	assert_string_contains(problems, "part_indent_px")

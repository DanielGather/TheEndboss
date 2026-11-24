extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 4, Regel 8): Texte und Symbole der
# Seitenleiste, die nicht zu einem Feature gehören: Gruppenüberschriften und die Symbole von
# Einstellungen, Patchnotes und Beenden.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/navigation_ui_config.tres"


func test_all_navigation_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, NavigationUiConfig)

	assert_gt(all_configs.size(), 0, "Keine NavigationUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as NavigationUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_group_titles_are_german() -> void:
	var config := load(CONFIG_PATH) as NavigationUiConfig

	assert_eq(config.get_group_title(FeatureEntry.NavGroup.COMBAT), "Kampf")
	assert_eq(config.get_group_title(FeatureEntry.NavGroup.CHARACTER), "Figur")
	assert_eq(config.get_group_title(FeatureEntry.NavGroup.CRAFTING), "Handwerk")
	assert_eq(config.get_group_title(FeatureEntry.NavGroup.TRADE), "Handel")
	assert_eq(config.get_group_title(FeatureEntry.NavGroup.ACCOUNT), "Konto")


func test_the_footer_symbols_are_lucide_icons() -> void:
	var config := load(CONFIG_PATH) as NavigationUiConfig

	for icon: Texture2D in [config.settings_icon, config.patch_notes_icon, config.quit_icon]:
		assert_string_starts_with(icon.resource_path, "res://assets/icons/lucide/")


func test_an_empty_group_title_is_rejected() -> void:
	var config := (load(CONFIG_PATH) as NavigationUiConfig).duplicate() as NavigationUiConfig
	config.account_title = ""

	assert_string_contains(" ".join(config.validate()), "account_title")


func test_a_missing_symbol_is_rejected() -> void:
	var config := (load(CONFIG_PATH) as NavigationUiConfig).duplicate() as NavigationUiConfig
	config.quit_icon = null

	assert_string_contains(" ".join(config.validate()), "quit_icon")


func test_a_sidebar_without_width_is_rejected() -> void:
	var config := (load(CONFIG_PATH) as NavigationUiConfig).duplicate() as NavigationUiConfig
	config.sidebar_width_px = 0

	assert_string_contains(" ".join(config.validate()), "sidebar_width_px")

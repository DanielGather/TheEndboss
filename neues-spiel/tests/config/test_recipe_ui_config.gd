extends GutTest

# Portiert aus recipeUi.config.ts (TheIdle), ohne TS-Test (die Referenz hat keinen dafür).
# `RECIPE_ICON_UI` ist dort ein Objekt mit den Größen der Rezept-Symbole; hier die Config-Resource
# `RecipeUiConfig`, gemeinsam für alle Rezept-Fenster (Schmelze, später Schmiede).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# gegen die Zahlen der Referenz. Dazu kommen zwei Werte, die in der Referenz in `index.css` stehen
# (`.recipe-list { width: 260px }`, `.recipe-list__entry--locked { opacity: 0.55 }`).

const CONFIG_DIRECTORY: String = "res://src/config"
const RECIPE_UI_CONFIG_PATH: String = "res://src/config/recipe_ui_config.tres"


func _valid_config() -> RecipeUiConfig:
	var config := RecipeUiConfig.new()
	config.list_icon_size_px = 36
	config.detail_icon_size_px = 84
	config.material_icon_size_px = 24
	config.icon_inset_px = 6
	config.list_width_px = 260
	config.locked_entry_opacity = 0.55
	return config


func test_all_recipe_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, RecipeUiConfig)

	assert_gt(all_configs.size(), 0, "Keine RecipeUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq((config as RecipeUiConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_reference_project() -> void:
	# RECIPE_ICON_UI: listSizePx 36, detailSizePx 84, materialSizePx 24, insetPx 6.
	var config := load(RECIPE_UI_CONFIG_PATH) as RecipeUiConfig
	assert_not_null(config, "%s lässt sich nicht als RecipeUiConfig laden" % RECIPE_UI_CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.list_icon_size_px, 36)
	assert_eq(config.detail_icon_size_px, 84)
	assert_eq(config.material_icon_size_px, 24)
	assert_eq(config.icon_inset_px, 6)
	assert_eq(config.list_width_px, 260)
	assert_almost_eq(config.locked_entry_opacity, 0.55, 0.0001)


func test_a_valid_config_has_no_problems() -> void:
	assert_eq(_valid_config().validate(), [] as Array[String])


func test_a_size_of_zero_is_rejected() -> void:
	for property_name: String in [
		"list_icon_size_px", "detail_icon_size_px", "material_icon_size_px"
	]:
		var config := _valid_config()
		config.set(property_name, 0)

		assert_string_contains(" ".join(config.validate()), property_name)


func test_a_negative_inset_is_rejected() -> void:
	var config := _valid_config()
	config.icon_inset_px = -1

	assert_string_contains(" ".join(config.validate()), "icon_inset_px")


func test_a_list_width_of_zero_is_rejected() -> void:
	var config := _valid_config()
	config.list_width_px = 0

	assert_string_contains(" ".join(config.validate()), "list_width_px")


func test_an_opacity_outside_zero_to_one_is_rejected() -> void:
	for opacity: float in [-0.1, 0.0, 1.1]:
		var config := _valid_config()
		config.locked_entry_opacity = opacity

		assert_string_contains(" ".join(config.validate()), "locked_entry_opacity")


func test_an_inset_that_leaves_no_room_for_the_icon_is_rejected() -> void:
	# Der Platzhalter ist (Größe - 2 * Abstand) groß: Bei 18 wäre die Liste auf Größe 0.
	var config := _valid_config()
	config.icon_inset_px = 18

	assert_string_contains(" ".join(config.validate()), "icon_inset_px")

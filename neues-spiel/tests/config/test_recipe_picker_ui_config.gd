extends GutTest

# Neu (Regel 8): `RecipePickerUiConfig`, die Maße und Texte der Rezeptübersicht des Juweliers, und
# `RecipeChoice`, das ein Rezept für die Übersicht aufbereitet.

const CONFIG_PATH: String = "res://src/config/recipe_picker_ui_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_the_real_config_is_valid() -> void:
	var config := load(CONFIG_PATH) as RecipePickerUiConfig

	assert_eq(config.validate(), [] as Array[String])


func test_the_config_refuses_bad_sizes_and_missing_placeholders() -> void:
	var config := RecipePickerUiConfig.new()
	config.card_width_px = 0
	config.preview_cell_px = 0
	config.locked_alpha = 2.0
	config.footprint_format = "ohne Platzhalter"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "card_width_px")
	assert_string_contains(problems, "preview_cell_px")
	assert_string_contains(problems, "locked_alpha")
	assert_string_contains(problems, "footprint_format braucht den Platzhalter {width}")


func test_the_footprint_of_a_plain_piece_is_its_size_and_cells() -> void:
	var config := RecipePickerUiConfig.new()
	var shape := ItemShape.from_rows(PackedStringArray(["XX", "X."]))

	assert_eq(config.describe_footprint(shape), "2×2 · 3 Felder")


# Wunsch von Daniel, 05.12.2026: Ein Ring belegt „1 Feld“, nicht „1 Felder“.
func test_the_footprint_of_a_single_cell_is_singular() -> void:
	var config := RecipePickerUiConfig.new()
	var shape := ItemShape.from_rows(PackedStringArray(["X"]))

	assert_eq(config.describe_footprint(shape), "1×1 · 1 Feld")


# Seit 23.11.2026 (Daniel) belegt ein Rahmen nur seine Fläche; die Karte nennt deshalb nur sie.
func test_the_footprint_of_a_frame_is_its_area() -> void:
	var config := RecipePickerUiConfig.new()
	var shape := ItemShape.from_rows(PackedStringArray([".XXX.", "XOOOX", "XOOX.", ".XX.."]))

	assert_eq(config.describe_footprint(shape), "3×2 · 5 Felder")


func test_a_choice_for_an_open_recipe_shows_cost_and_xp() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var config := load(CONFIG_PATH) as RecipePickerUiConfig

	# craft_copper_setting_frame: Level 1, 10 Kupferbarren, +25 XP, ergibt die "Fassung".
	var choice := RecipeChoice.from_recipe(
		content.get_jewelcrafting_recipe("craft_copper_setting_frame"),
		"Klein",
		[] as Array[String],
		1,
		content,
		config
	)

	assert_eq(choice.title, "Fassung")
	assert_eq(choice.subtitle, "10 Barren · +25 XP")
	assert_false(choice.is_locked)


func test_a_choice_for_a_recipe_above_the_level_is_locked() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var config := load(CONFIG_PATH) as RecipePickerUiConfig
	var recipe := content.get_jewelcrafting_recipe("craft_copper_bar_frame")

	var choice := RecipeChoice.from_recipe(recipe, "Groß", [] as Array[String], 1, content, config)

	assert_true(choice.is_locked)
	assert_eq(choice.subtitle, "🔒 ab Lvl 5 · 20 Barren")

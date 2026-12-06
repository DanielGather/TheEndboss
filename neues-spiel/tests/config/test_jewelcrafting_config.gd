extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 7, 8 und 9): die Configs des Juweliers. Jede Resource-Klasse
# hat einen Test, der alle zugehörigen .tres lädt und `validate()` aufruft (Regel 8). Erwartet nach
# dem PRD: Level-Cap 20, die eigene Kurve (PRD Juwelier v2, Abschnitt 5), das Rezept des
# Keilrahmens mit 20 Kupferbarren, 60 XP und Level 1, die Farben Kupfer und Gold.

const CONFIG_DIRECTORY: String = "res://src/config"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_all_frame_ui_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, FrameUiConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as FrameUiConfig).validate(), [] as Array[String], config.resource_path)


func test_all_jewelcrafting_ui_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, JewelcraftingUiConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq(
			(config as JewelcraftingUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_all_jewelcrafting_recipe_files_are_valid() -> void:
	var recipes := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, JewelcraftingRecipeDef)

	assert_eq(recipes.size(), 19, "Keilrahmen und 18 Rahmen des Katalogs")
	for recipe in recipes:
		assert_eq(
			(recipe as JewelcraftingRecipeDef).validate(), [] as Array[String], recipe.resource_path
		)


func test_the_frame_colors_are_copper_and_gold() -> void:
	var config := load("res://src/config/frame_ui_config.tres") as FrameUiConfig

	assert_eq(config.frame_color, Color("b87333"))
	assert_eq(config.bonus_cell_color, Color(0.72, 0.45, 0.2, 0.18))
	assert_eq(config.complete_glow_color, Color("ffc23d"))


func test_a_frame_config_with_no_cell_size_is_rejected() -> void:
	var config := FrameUiConfig.new()
	config.preview_cell_size_px = 0

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "preview_cell_size_px")


func test_invisible_frame_colors_are_rejected() -> void:
	var config := FrameUiConfig.new()
	config.frame_color = Color(1, 1, 1, 0)
	config.bonus_cell_color = Color(1, 1, 1, 0)

	assert_eq(config.validate().size(), 2)


func test_the_wedge_frame_recipe_costs_20_ingots_and_has_no_requirement() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	var recipe := content.get_jewelcrafting_recipe("craft_copper_wedge_frame")

	assert_not_null(recipe)
	assert_eq(recipe.output_item_id, "copper_wedge_frame")
	assert_null(recipe.unlock_requirement)
	assert_false(recipe.is_locked)
	assert_eq(recipe.inputs.size(), 1)
	assert_eq(recipe.inputs[0].item_id, "ingot_copper")
	assert_eq(recipe.inputs[0].quantity, 20)
	assert_eq(recipe.get_skill_type(), Skills.SkillType.JEWELCRAFTING)
	assert_eq(recipe.get_output_quantity(), 1)


func test_the_game_content_wires_the_recipes() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.jewelcrafting_recipes.size(), 19)
	assert_eq(content.validate(), [] as Array[String])


func test_a_recipe_for_a_normal_equipment_item_is_rejected_by_the_game_content() -> void:
	var content := ContentFixture.build_content()
	var recipe := JewelcraftingRecipeDef.new()
	recipe.id = "craft_hat_at_the_jeweler"
	recipe.output_item_id = "gear_head"
	recipe.inputs = [RecipeInput.create("ingot_copper", 1)]
	content.jewelcrafting_recipes = [recipe]

	var problems := " ".join(content.validate())

	assert_string_contains(problems, "Juwelier-Rezept")
	assert_string_contains(problems, "weder Rahmen noch Schmuck")


func test_the_jewelcrafting_ui_config_rejects_templates_without_their_placeholders() -> void:
	var config := JewelcraftingUiConfig.new()
	config.placement_bonus_format = "Bonus"
	config.crafted_format = "hergestellt"
	config.panel_title = " "

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "panel_title")
	assert_string_contains(problems, "placement_bonus_format")
	assert_string_contains(problems, "crafted_format")


func test_the_group_titles_are_gross_klein_mehrfach() -> void:
	var config := JewelcraftingUiConfig.new()

	assert_eq(config.get_group_title(FrameDef.CatalogGroup.LARGE), "Groß")
	assert_eq(config.get_group_title(FrameDef.CatalogGroup.SMALL), "Klein")
	assert_eq(config.get_group_title(FrameDef.CatalogGroup.MULTI), "Mehrfach")


func test_a_missing_group_title_is_rejected() -> void:
	var config := JewelcraftingUiConfig.new()
	config.catalog_group_titles = ["Groß", "Klein"] as Array[String]

	assert_string_contains("\n".join(config.validate()), "catalog_group_titles")


func test_an_empty_group_title_is_rejected() -> void:
	var config := JewelcraftingUiConfig.new()
	config.catalog_group_titles = ["Groß", " ", "Mehrfach"] as Array[String]

	assert_string_contains("\n".join(config.validate()), "catalog_group_titles[1]")


func test_the_frame_def_defaults_to_the_large_group_without_order() -> void:
	var frame := FrameDef.new()

	assert_eq(frame.catalog_group, FrameDef.CatalogGroup.LARGE)
	assert_eq(frame.sort_order, 0)


func test_the_list_height_must_be_positive() -> void:
	var config := JewelcraftingUiConfig.new()
	config.list_height_px = 0

	assert_string_contains("\n".join(config.validate()), "list_height_px")

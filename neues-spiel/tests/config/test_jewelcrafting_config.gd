extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 7, 8 und 9): die Configs des Juweliers. Jede Resource-Klasse
# hat einen Test, der alle zugehörigen .tres lädt und `validate()` aufruft (Regel 8). Erwartet nach
# dem PRD: Level-Cap 20, die eigene Kurve (PRD Juwelier v2, Abschnitt 5), das Rezept des
# Keilrahmens mit 20 Kupferbarren, 60 XP und Level 1, die Farben Kupfer und Gold.

const CONFIG_DIRECTORY: String = "res://src/config"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const JEWELCRAFTING_SKILL_PATH: String = "res://src/config/skills/jewelcrafting.tres"
const SMITHING_SKILL_PATH: String = "res://src/config/skills/smithing.tres"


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

	assert_eq(recipes.size(), 22, "Keilrahmen, 18 Rahmen des Katalogs und 3 Schmuckstücke")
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
	config.preview_bonus_border_px = -1

	var problems := config.validate()

	assert_eq(problems.size(), 2)
	assert_string_contains(problems[0], "preview_cell_size_px")
	assert_string_contains(problems[1], "preview_bonus_border_px")


func test_invisible_frame_colors_are_rejected() -> void:
	var config := FrameUiConfig.new()
	config.frame_color = Color(1, 1, 1, 0)
	config.bonus_cell_color = Color(1, 1, 1, 0)

	assert_eq(config.validate().size(), 2)


func test_the_jewelcrafting_skill_has_level_cap_20_and_the_curve_of_the_prd() -> void:
	var jewelcrafting := load(JEWELCRAFTING_SKILL_PATH) as SkillConfig
	var expected_curve: Array[int] = [
		60, 90, 120, 150, 180, 200, 220, 240, 260, 280, 290, 310, 350, 400, 450, 520, 600, 700, 800
	]

	assert_eq(jewelcrafting.max_level, 20)
	assert_eq(jewelcrafting.xp_per_level.size(), 19)
	assert_eq(jewelcrafting.xp_per_level, expected_curve)
	for step_xp in jewelcrafting.xp_per_level:
		assert_gt(step_xp, 0)
	assert_eq(jewelcrafting.validate(), [] as Array[String])


func test_level_13_needs_2400_xp_and_the_curve_has_no_kink() -> void:
	var curve := (load(JEWELCRAFTING_SKILL_PATH) as SkillConfig).build_level_curve()

	assert_eq(curve.xp_to_reach_level(13), 2400, "Summe der ersten 12 Schritte")
	assert_eq(curve.level_for_xp(2399), 12)
	assert_eq(curve.level_for_xp(2400), 13)
	var previous_step := 0
	for level in range(1, 20):
		var step := curve.xp_to_reach_level(level + 1) - curve.xp_to_reach_level(level)
		assert_gte(step, previous_step, "Schritt %d -> %d wird nie billiger" % [level, level + 1])
		previous_step = step


func test_the_smithing_curve_stays_as_it_was() -> void:
	var smithing := load(SMITHING_SKILL_PATH) as SkillConfig

	assert_eq(smithing.xp_per_level[8], 1600)
	assert_eq(smithing.xp_per_level[9], 1255)


func test_the_wedge_frame_recipe_costs_20_ingots_and_gives_60_xp_at_level_1() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	var recipe := content.get_jewelcrafting_recipe("craft_copper_wedge_frame")

	assert_not_null(recipe)
	assert_eq(recipe.output_item_id, "copper_wedge_frame")
	assert_eq(recipe.required_level, 1)
	assert_eq(recipe.xp_reward, 60)
	assert_eq(recipe.inputs.size(), 1)
	assert_eq(recipe.inputs[0].item_id, "ingot_copper")
	assert_eq(recipe.inputs[0].quantity, 20)
	assert_eq(recipe.get_skill_type(), Skills.SkillType.JEWELCRAFTING)
	assert_eq(recipe.get_output_quantity(), 1)


func test_the_game_content_wires_the_skill_and_the_recipe() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_not_null(content.jewelcrafting_skill)
	assert_same(
		content.get_skill_config(Skills.SkillType.JEWELCRAFTING), content.jewelcrafting_skill
	)
	assert_eq(content.jewelcrafting_recipes.size(), 22)
	assert_eq(content.validate(), [] as Array[String])


func test_a_recipe_for_a_normal_equipment_item_is_rejected_by_the_game_content() -> void:
	var content := ContentFixture.build_content()
	var recipe := JewelcraftingRecipeDef.new()
	recipe.id = "craft_hat_at_the_jeweler"
	recipe.output_item_id = "iron_hat"
	recipe.xp_reward = 5
	recipe.inputs = [RecipeInput.create("ingot_copper", 1)]
	content.jewelcrafting_recipes = [recipe]

	var problems := " ".join(content.validate())

	assert_string_contains(problems, "Juwelier-Rezept")
	assert_string_contains(problems, "weder Rahmen noch Schmuck")


func test_a_jewelcrafting_recipe_above_the_skill_level_range_is_rejected() -> void:
	var content := ContentFixture.build_content()
	var recipe := (
		(
			(load(GAME_CONTENT_PATH) as GameContent)
			. get_jewelcrafting_recipe("craft_copper_wedge_frame")
			. duplicate()
		)
		as JewelcraftingRecipeDef
	)
	recipe.required_level = 999
	content.items.append(load("res://src/config/items/copper_wedge_frame.tres") as ItemDef)
	content.jewelcrafting_recipes = [recipe]

	assert_string_contains(" ".join(content.validate()), "liegt über dem Höchstlevel")


func test_the_jewelcrafting_ui_config_rejects_templates_without_their_placeholders() -> void:
	var config := JewelcraftingUiConfig.new()
	config.level_format = "Level"
	config.placement_bonus_format = "Bonus"
	config.crafted_format = "%d vor %s"
	config.panel_title = " "

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "panel_title")
	assert_string_contains(problems, "level_format")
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

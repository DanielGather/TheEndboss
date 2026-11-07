extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 6): Schmuck im Juwelier-Fenster. Sortierung:
# zuerst die Gruppe Schmuck, danach Groß, Klein, Mehrfach; in jeder Gruppe nach benötigtem Level,
# dann nach `sort_order`, dann nach Name. Das Detail eines Schmuckstücks zeigt seine Werte statt der
# Formvorschau und der Rahmen-Boni. Die Rezepte baut der Test selbst; die echten Rezepte prüfen
# test_jewelry_recipes.gd und test_jewelcrafting_panel.gd.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const DetailScene = preload("res://src/features/jewelcrafting/jewelcrafting_recipe_detail.tscn")

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _recipe(
	output_item_id: String, required_level: int, recipe_id: String = ""
) -> JewelcraftingRecipeDef:
	var recipe := JewelcraftingRecipeDef.new()
	recipe.id = recipe_id if not recipe_id.is_empty() else "craft_%s" % output_item_id
	recipe.output_item_id = output_item_id
	recipe.required_level = required_level
	recipe.xp_reward = 10
	recipe.inputs = [RecipeInput.create("ingot_copper", 2)]
	return recipe


func _detail() -> JewelcraftingRecipeDetail:
	return add_child_autofree(DetailScene.instantiate()) as JewelcraftingRecipeDetail


func _show(detail: JewelcraftingRecipeDetail, recipe: JewelcraftingRecipeDef) -> void:
	detail.show_recipe(recipe, _content, {"ingot_copper": 99}, 0, Outcome.success())


func _node(detail: JewelcraftingRecipeDetail, node_name: String) -> Control:
	return detail.get_node("%" + node_name) as Control


# Sortierung


func test_jewelry_is_listed_before_the_frames_sorted_by_level() -> void:
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("copper_signet_ring", 8),
		_recipe("copper_wedge_frame", 1),
		_recipe("copper_necklace", 3),
		_recipe("copper_setting_frame", 1),
		_recipe("copper_ring", 1),
	]

	var sorted_recipes := JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	var sorted_ids: Array[String] = []
	for recipe in sorted_recipes:
		sorted_ids.append(recipe.output_item_id)
	assert_eq(
		sorted_ids,
		(
			[
				"copper_ring",
				"copper_necklace",
				"copper_signet_ring",
				"copper_wedge_frame",
				"copper_setting_frame",
			]
			as Array[String]
		)
	)


func test_frames_of_one_group_are_sorted_by_level_before_sort_order() -> void:
	# Klein: Winkel (sort_order 3) ab Level 2 steht hinter Schiene (sort_order 2) und Fassung
	# (sort_order 1), beide ab Level 1; Groß: Kristall (Level 7) hinter dem Keilrahmen (Level 1).
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("copper_angle_frame", 2),
		_recipe("copper_crystal_frame", 7),
		_recipe("copper_rail_frame", 1),
		_recipe("copper_setting_frame", 1),
		_recipe("copper_wedge_frame", 1),
	]

	var sorted_recipes := JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	var sorted_ids: Array[String] = []
	for recipe in sorted_recipes:
		sorted_ids.append(recipe.output_item_id)
	assert_eq(
		sorted_ids,
		(
			[
				"copper_wedge_frame",
				"copper_crystal_frame",
				"copper_setting_frame",
				"copper_rail_frame",
				"copper_angle_frame",
			]
			as Array[String]
		)
	)


func test_two_frames_with_the_same_level_and_order_are_sorted_by_name() -> void:
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("copper_ring", 1),
		_recipe("copper_necklace", 1),
	]

	var sorted_recipes := JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	assert_eq(sorted_recipes[0].output_item_id, "copper_necklace", "Kupferkette vor Kupferring")


func test_the_sorting_does_not_change_the_given_list() -> void:
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("copper_wedge_frame", 1), _recipe("copper_ring", 1)
	]

	JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	assert_eq(recipes[0].output_item_id, "copper_wedge_frame")


# Detail


func test_the_detail_of_jewelry_shows_its_stats_and_hides_the_frame_parts() -> void:
	var detail := _detail()

	_show(detail, _recipe("copper_signet_ring", 8))

	assert_true(_node(detail, "StatsHeading").visible)
	assert_true(_node(detail, "StatList").visible)
	var stat_texts: Array[String] = []
	for stat_line in _node(detail, "StatList").get_children():
		stat_texts.append((stat_line as Label).text)
	assert_eq(stat_texts.size(), 2, "Krit-Chance und Krit-Schaden")
	for frame_only_node: String in [
		"ShapeHeading",
		"Preview",
		"LegendLabel",
		"BonusHeading",
		"BonusCellsLabel",
		"PlacementBonusLabel",
		"CompleteBonusLabel",
		"ActiveOnlyLabel",
	]:
		assert_false(_node(detail, frame_only_node).visible, frame_only_node)


func test_the_stats_of_jewelry_are_the_values_of_the_item() -> void:
	var detail := _detail()

	_show(detail, _recipe("copper_ring", 1))

	var first_line := _node(detail, "StatList").get_child(0) as Label
	assert_string_contains(first_line.text, "1,5")
	assert_string_contains(first_line.text, "Krit")


func test_the_detail_of_a_frame_shows_the_frame_parts_and_no_stats() -> void:
	var detail := _detail()

	_show(detail, _recipe("copper_setting_frame", 1))

	assert_false(_node(detail, "StatsHeading").visible)
	assert_false(_node(detail, "StatList").visible)
	for frame_node: String in ["ShapeHeading", "Preview", "BonusHeading", "PlacementBonusLabel"]:
		assert_true(_node(detail, frame_node).visible, frame_node)


func test_switching_from_jewelry_back_to_a_frame_restores_the_frame_parts() -> void:
	var detail := _detail()

	_show(detail, _recipe("copper_ring", 1))
	_show(detail, _recipe("copper_setting_frame", 1))

	assert_true(_node(detail, "Preview").visible)
	assert_false(_node(detail, "StatList").visible)


func test_the_detail_of_jewelry_shows_level_reward_and_material_like_a_frame() -> void:
	var detail := _detail()

	_show(detail, _recipe("copper_necklace", 3))

	assert_eq((_node(detail, "RewardLabel") as Label).text, "Belohnung: +10 XP")
	assert_true((_node(detail, "CraftButton") as Button).visible)
	assert_false((_node(detail, "CraftButton") as Button).disabled)

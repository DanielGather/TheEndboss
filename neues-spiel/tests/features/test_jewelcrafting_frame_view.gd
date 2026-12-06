extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier): die Rahmen im Juwelier-Fenster. Sortierung: Groß, Klein,
# Mehrfach; in jeder Gruppe nach `sort_order`, dann nach Name. Das Detail zeigt Formvorschau und
# Boni des Rahmens. Schmuck stellt der Juwelier seit dem Item-Umbau nicht mehr her (PRD
# Item-Affixe 5): keine Gruppe „Schmuck“, keine Werte im Detail. Die Rezepte baut der Test selbst;
# die echten Rezepte prüft test_jewelcrafting_panel.gd.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const DetailScene = preload("res://src/features/jewelcrafting/jewelcrafting_recipe_detail.tscn")

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _recipe(output_item_id: String) -> JewelcraftingRecipeDef:
	var recipe := JewelcraftingRecipeDef.new()
	recipe.id = "craft_%s" % output_item_id
	recipe.output_item_id = output_item_id
	recipe.inputs = [RecipeInput.create("ingot_copper", 2)]
	return recipe


func _detail() -> JewelcraftingRecipeDetail:
	return add_child_autofree(DetailScene.instantiate()) as JewelcraftingRecipeDetail


func _node(detail: JewelcraftingRecipeDetail, node_name: String) -> Control:
	return detail.get_node("%" + node_name) as Control


# Sortierung


func test_frames_of_one_group_are_sorted_by_sort_order() -> void:
	# Klein: Winkel (sort_order 3) steht hinter Schiene (sort_order 2) und Fassung
	# (sort_order 1); Groß: Kristall (sort_order 1) hinter dem Keilrahmen (sort_order 0).
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("copper_angle_frame"),
		_recipe("copper_crystal_frame"),
		_recipe("copper_rail_frame"),
		_recipe("copper_setting_frame"),
		_recipe("copper_wedge_frame"),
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


func test_the_sorting_does_not_change_the_given_list() -> void:
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("copper_setting_frame"), _recipe("copper_wedge_frame")
	]

	JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	assert_eq(recipes[0].output_item_id, "copper_setting_frame")


# Detail


func test_the_detail_of_a_frame_shows_the_frame_parts_and_no_stats() -> void:
	var detail := _detail()

	detail.show_recipe(
		_recipe("copper_setting_frame"), _content, {"ingot_copper": 99}, 0, Outcome.success()
	)

	assert_null(detail.get_node_or_null("%StatsHeading"), "Werte hatte nur Schmuck")
	assert_null(detail.get_node_or_null("%StatList"))
	for frame_node: String in ["ShapeHeading", "Preview", "BonusHeading", "PlacementBonusLabel"]:
		assert_true(_node(detail, frame_node).visible, frame_node)

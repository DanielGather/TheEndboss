extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 6): Schmuck im Juwelier-Fenster. Sortierung:
# zuerst die Gruppe Schmuck, danach Groß, Klein, Mehrfach; in jeder Gruppe
# nach `sort_order`, dann nach Name (ein Level gibt es nicht mehr, Daniel 06.12.2026). Das
# Detail eines Schmuckstücks zeigt seine Werte statt der
# Formvorschau und der Rahmen-Boni. Die Rezepte baut der Test selbst; die echten Rezepte prüfen
# test_jewelry_recipes.gd und test_jewelcrafting_panel.gd.
# Seit dem Item-Umbau hat echter Schmuck (gear_ring "Ring", gear_neck "Amulett", warlock_ring
# "Warlock-Ring") keine festen Werte mehr und kein Rezept. Für die Werte im Detail baut der Test
# deshalb ein eigenes Schmuckstück mit festen Werten (`TEST_JEWEL`: +1,5 % Krit-Chance, +10 %
# Krit-Schaden) in eine Kopie des Inhalts.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const DetailScene = preload("res://src/features/jewelcrafting/jewelcrafting_recipe_detail.tscn")
const TEST_JEWEL: String = "test_signet"

var _content: GameContent


func before_all() -> void:
	_content = (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	var items: Array[ItemDef] = []
	items.append_array(_content.items)
	items.append(_build_test_jewel())
	_content.items = items


func _build_test_jewel() -> GridEquipmentItemDef:
	var jewel := GridEquipmentItemDef.new()
	jewel.id = TEST_JEWEL
	jewel.display_name = "Test-Siegelring"
	jewel.icon_ref = "equip-gear_ring"
	jewel.equipment_slot = GridEquipmentItemDef.EquipmentSlot.RING
	jewel.shape = ItemShape.from_rows(PackedStringArray(["X"]))
	var fixed_values: Dictionary[Stats.StatKey, float] = {
		Stats.StatKey.CRIT_CHANCE: 0.015, Stats.StatKey.CRIT_DAMAGE: 0.1
	}
	jewel.stats = StatBlock.with_values(fixed_values)
	return jewel


func _recipe(output_item_id: String, recipe_id: String = "") -> JewelcraftingRecipeDef:
	var recipe := JewelcraftingRecipeDef.new()
	recipe.id = recipe_id if not recipe_id.is_empty() else "craft_%s" % output_item_id
	recipe.output_item_id = output_item_id
	recipe.inputs = [RecipeInput.create("ingot_copper", 2)]
	return recipe


func _detail() -> JewelcraftingRecipeDetail:
	return add_child_autofree(DetailScene.instantiate()) as JewelcraftingRecipeDetail


func _show(detail: JewelcraftingRecipeDetail, recipe: JewelcraftingRecipeDef) -> void:
	detail.show_recipe(recipe, _content, {"ingot_copper": 99}, 0, Outcome.success())


func _node(detail: JewelcraftingRecipeDetail, node_name: String) -> Control:
	return detail.get_node("%" + node_name) as Control


# Sortierung


func test_jewelry_is_listed_before_the_frames_sorted_by_name() -> void:
	# Schmuck hat keinen Rahmen und damit keine Reihenfolge im Katalog: Er steht nach Namen
	# (Amulett, Ring, Warlock-Ring), dann die Rahmen Groß vor Klein.
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("warlock_ring"),
		_recipe("copper_wedge_frame"),
		_recipe("gear_ring"),
		_recipe("copper_setting_frame"),
		_recipe("gear_neck"),
	]

	var sorted_recipes := JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	var sorted_ids: Array[String] = []
	for recipe in sorted_recipes:
		sorted_ids.append(recipe.output_item_id)
	assert_eq(
		sorted_ids,
		(
			[
				"gear_neck",
				"gear_ring",
				"warlock_ring",
				"copper_wedge_frame",
				"copper_setting_frame",
			]
			as Array[String]
		)
	)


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


func test_two_frames_with_the_same_level_and_order_are_sorted_by_name() -> void:
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("gear_ring"),
		_recipe("gear_neck"),
	]

	var sorted_recipes := JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	assert_eq(sorted_recipes[0].output_item_id, "gear_neck", "Amulett vor Ring")


func test_the_sorting_does_not_change_the_given_list() -> void:
	var recipes: Array[JewelcraftingRecipeDef] = [
		_recipe("copper_wedge_frame"), _recipe("gear_ring")
	]

	JewelcraftingPanel.sort_recipes_by_catalog(recipes, _content)

	assert_eq(recipes[0].output_item_id, "copper_wedge_frame")


# Detail


func test_the_detail_of_jewelry_shows_its_stats_and_hides_the_frame_parts() -> void:
	var detail := _detail()

	_show(detail, _recipe(TEST_JEWEL))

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

	_show(detail, _recipe(TEST_JEWEL))

	var first_line := _node(detail, "StatList").get_child(0) as Label
	var second_line := _node(detail, "StatList").get_child(1) as Label
	assert_eq(first_line.text, "+1,5 % Kritische Trefferchance")
	assert_eq(second_line.text, "+10 % Kritischer Schaden")


func test_real_jewelry_has_no_fixed_stats_to_show() -> void:
	# Echter Schmuck würfelt seine Werte je Stück; die Item-Definition trägt keine.
	var detail := _detail()

	_show(detail, _recipe("gear_ring"))

	assert_eq(_node(detail, "StatList").get_child_count(), 0)


func test_the_detail_of_a_frame_shows_the_frame_parts_and_no_stats() -> void:
	var detail := _detail()

	_show(detail, _recipe("copper_setting_frame"))

	assert_false(_node(detail, "StatsHeading").visible)
	assert_false(_node(detail, "StatList").visible)
	for frame_node: String in ["ShapeHeading", "Preview", "BonusHeading", "PlacementBonusLabel"]:
		assert_true(_node(detail, frame_node).visible, frame_node)


func test_switching_from_jewelry_back_to_a_frame_restores_the_frame_parts() -> void:
	var detail := _detail()

	_show(detail, _recipe("gear_ring"))
	_show(detail, _recipe("copper_setting_frame"))

	assert_true(_node(detail, "Preview").visible)
	assert_false(_node(detail, "StatList").visible)


func test_the_detail_of_jewelry_shows_material_and_button_like_a_frame_but_no_reward() -> void:
	var detail := _detail()

	_show(detail, _recipe("gear_neck"))

	assert_null(detail.get_node_or_null("%RewardLabel"))
	assert_true((_node(detail, "CraftButton") as Button).visible)
	assert_false((_node(detail, "CraftButton") as Button).disabled)

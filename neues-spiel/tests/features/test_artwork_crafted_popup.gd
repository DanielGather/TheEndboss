extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.3, Etappe 5): Herstell-Moment. Ein Kunstwerk öffnet
# in der Mitte ein Pop-up mit großem Symbol, Goldrand, Name "Kupferring – Kunstwerk", den Werten
# (Kupferring-Werte mal 1,3) und dem Effekt mit Erklärung; Klick, Esc oder der Knopf schließen es.
# Erlesen und Meisterwerk lassen nur das Symbol in der Farbe der Stufe aufblitzen, Gut und Normal
# bleiben still.

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const TIER := ItemQuality.Tier


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _craft_ring_as(panel: JewelcraftingPanel, tier: ItemQuality.Tier, effect_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if (
			child is RecipeListEntry
			and (child as RecipeListEntry).get_recipe_id() == "craft_copper_ring"
		):
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()
	GameState.debug_force_next_quality(tier, effect_id)
	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()


func _header_color(panel: JewelcraftingPanel) -> Color:
	return (panel.get_node("%Detail") as JewelcraftingRecipeDetail).get_icon_modulate()


func _label_texts(popup: ArtworkCraftedPopup) -> Array[String]:
	var texts: Array[String] = []
	for label in popup.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	return texts


func test_an_artwork_opens_the_popup_with_name_stats_and_effect() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))

	_craft_ring_as(panel, TIER.ARTWORK, "twin_fire")

	var popup := panel.get_artwork_popup()
	assert_not_null(popup)
	assert_true(popup.visible)
	var texts := _label_texts(popup)
	assert_has(texts, "Kupferring – Kunstwerk")
	assert_has(texts, "Kunstwerk-Effekt: Zwillingsfeuer")
	var twin_fire := panel_effect_text("twin_fire")
	assert_has(texts, twin_fire)


func panel_effect_text(effect_id: String) -> String:
	return GameState.game_content.artwork_effect_pool.get_effect(effect_id).describe()


func test_the_popup_shows_the_stats_with_the_artwork_bonus() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	var ring_stats := (GameState.game_content.get_item("copper_ring") as GridEquipmentItemDef).stats
	var expected_list := autofree(ItemStatList.new()) as ItemStatList
	expected_list.show_stats(StatCalculator.scale_item_stats(ring_stats, 0.0, null, 1.3))

	_craft_ring_as(panel, TIER.ARTWORK, "twin_fire")

	var stat_list := panel.get_artwork_popup().find_child("StatList", true, false) as ItemStatList
	assert_eq(stat_list.get_child_count(), 1)
	assert_eq((stat_list.get_child(0) as Label).text, (expected_list.get_child(0) as Label).text)


func test_the_popup_has_the_gold_border_of_the_artwork_tier() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))

	_craft_ring_as(panel, TIER.ARTWORK, "twin_fire")

	var style := panel.get_artwork_popup().get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(style.border_color, Color("ffc23d"))
	assert_eq(style.border_width_left, 4)


func test_the_close_button_hides_the_popup() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	_craft_ring_as(panel, TIER.ARTWORK, "twin_fire")

	(panel.get_artwork_popup().find_child("CloseButton", true, false) as Button).pressed.emit()

	assert_false(panel.get_artwork_popup().visible)


func test_a_click_inside_the_popup_hides_it() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	_craft_ring_as(panel, TIER.ARTWORK, "twin_fire")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true

	(panel.get_artwork_popup().find_child("Column", true, false) as Control).gui_input.emit(click)

	assert_false(panel.get_artwork_popup().visible)


func test_a_masterwork_flashes_the_icon_without_a_popup() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))

	_craft_ring_as(panel, TIER.MASTERWORK, "")

	assert_null(panel.get_artwork_popup())
	var flash := _header_color(panel)
	assert_gt(flash.b, 1.0, "Lila: Blau über 1 heißt aufgehellt")
	assert_gt(flash.b, flash.g)


func test_a_fine_ring_flashes_in_blue() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))

	_craft_ring_as(panel, TIER.FINE, "")

	var flash := _header_color(panel)
	assert_gt(flash.b, flash.r)


func test_good_and_normal_rings_stay_quiet() -> void:
	for tier: ItemQuality.Tier in [TIER.GOOD, TIER.NORMAL]:
		var panel := _build_panel()
		start_game_with(new_character_with_inventory({"ingot_copper": 2}))

		_craft_ring_as(panel, tier, "")

		assert_eq(_header_color(panel), Color.WHITE)
		assert_null(panel.get_artwork_popup())


func test_a_frame_never_flashes_or_pops_up() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 10}))
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if (
			child is RecipeListEntry
			and (child as RecipeListEntry).get_recipe_id() == "craft_copper_setting_frame"
		):
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()
	GameState.debug_force_next_quality(TIER.ARTWORK, "twin_fire")

	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()

	assert_null(panel.get_artwork_popup())
	assert_eq(_header_color(panel), Color.WHITE)

extends MainTestCase

# Neu, ohne TS-Vorlage: Das Juwelier-Fenster bleibt bei jedem der 19 Rahmen im Bildschirm. Gemessen
# wird in der Hauptszene bei der Basisauflösung 1920 x 1080: Der Panelbereich ist dort 1632 x 929
# Pixel groß (Navigation 240 Pixel, Seitenspalte ausgeblendet). Horizontales Scrollen ist aus, ein
# zu breites Fenster würde also abgeschnitten; ein langer Rahmenname darf es nicht verbreitern, und
# die Rezeptliste (19 Einträge) scrollt in einem eigenen Bereich, statt das Fenster hoch zu ziehen.


func _build_juwelier_in_main() -> MainScreen:
	start_game_with(new_character_with_inventory({"ingot_copper": 99}))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1920, 1080)
	add_child_autofree(viewport)
	var main := MainScene.instantiate() as MainScreen
	viewport.add_child(main)
	await wait_process_frames(3)
	for button in nav_buttons(main):
		if button.text == "Juwelier":
			button.pressed.emit()
	await wait_process_frames(3)
	return main


func test_every_frame_fits_into_the_panel_area_of_the_main_screen() -> void:
	var main := await _build_juwelier_in_main()
	var scroll := main.get_node("GameLayout/Frame/Body/PanelScroll") as ScrollContainer
	var host := main.get_node("%PanelHost") as Control
	var panel := main.find_children("*", "JewelcraftingPanel", true, false)[0] as JewelcraftingPanel
	var list := panel.get_node("%RecipeList") as RecipeList
	var craft_button := (panel.get_node("%Detail") as Control).get_node("%CraftButton") as Control

	var checked_recipes := 0
	for child in list.get_children():
		if not child is RecipeListEntry:
			continue
		var entry := child as RecipeListEntry
		(entry.get_node("%Frame") as Button).pressed.emit()
		await wait_process_frames(3)
		checked_recipes += 1

		var label := entry.get_recipe_id()
		assert_lte(host.get_combined_minimum_size().x, scroll.size.x, "%s: Breite" % label)
		assert_lte(host.get_combined_minimum_size().y, scroll.size.y, "%s: Höhe" % label)
		var button_bottom := (
			craft_button.get_global_rect().end.y - scroll.get_global_rect().position.y
		)
		assert_lte(button_bottom, scroll.size.y, "%s: Herstellen-Knopf" % label)
	assert_eq(checked_recipes, 22)


func test_the_width_does_not_depend_on_the_name_of_the_frame() -> void:
	var main := await _build_juwelier_in_main()
	var host := main.get_node("%PanelHost") as Control
	var panel := main.find_children("*", "JewelcraftingPanel", true, false)[0] as JewelcraftingPanel
	var list := panel.get_node("%RecipeList") as RecipeList

	# Seit PRD Juwelier v2 hat jeder Rahmen sein Freischalt-Level: "Juwelier-Level 13" ist eine
	# Ziffer breiter als "Juwelier-Level 5", und Schmuck hat statt der Formvorschau eine Wertliste.
	# Verglichen werden deshalb Rezepte derselben Art (Rahmen oder Schmuck) mit gleich vielen
	# Ziffern im Level; nur der Name darf die Breite nicht ändern.
	var widths_by_level_digits: Dictionary[int, Dictionary] = {}
	for child in list.get_children():
		if child is RecipeListEntry:
			(child.get_node("%Frame") as Button).pressed.emit()
			await wait_process_frames(3)
			var recipe := GameState.game_content.get_jewelcrafting_recipe(
				(child as RecipeListEntry).get_recipe_id()
			)
			var is_frame := (
				(
					(GameState.game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef)
					. frame
				)
				!= null
			)
			var layout_kind := str(recipe.required_level).length() * (1 if is_frame else -1)
			var widths: Dictionary = widths_by_level_digits.get(layout_kind, {})
			widths[host.get_combined_minimum_size().x] = true
			widths_by_level_digits[layout_kind] = widths

	for level_digits in widths_by_level_digits:
		var widths_of_group := widths_by_level_digits[level_digits]
		assert_eq(
			widths_of_group.size(),
			1,
			(
				"Layout %d (Ziffern des Levels, negativ = Schmuck): dieselbe Breite, gefunden: %s"
				% [level_digits, widths_of_group.keys()]
			)
		)


func test_the_recipe_list_scrolls_in_an_area_of_the_configured_height() -> void:
	var panel := (
		add_child_autofree(
			preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn").instantiate()
		)
		as JewelcraftingPanel
	)
	var config := panel.ui_config

	assert_eq(
		(panel.get_node("%ListScroll") as Control).custom_minimum_size.y,
		float(config.list_height_px)
	)

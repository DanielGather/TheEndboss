extends BagUiTestCase

# Neu (PRD GUI-Untermenüs P6, Stationsrahmen aus P4, Vorbild Schmiede P5): Oben rechts der
# Enzyklopädie-Knopf (die Berufszeile mit Level und XP ist am 06.12.2026 entfallen); das erste
# herstellbare Rezept ist vorgewählt (nie ein
# leerer Detailbereich); ein leerer Juwelier sagt, was zu tun ist; unten links die Nebenaktionen,
# rechts als einzige Hauptaktion "Herstellen · N Barren". Gesperrte Knöpfe nennen ihren Grund, und
# beim Öffnen liegt der Fokus auf dem sinnvollen nächsten Knopf. Die Übersicht fokussiert das
# gewählte Rezept.
#
# Erwartete Werte aus den Configs: Die Übersicht beginnt mit der Gruppe Groß, dort steht der
# Kupferne Keilrahmen (20 Barren) zuerst; die Fassung (10 Barren) ist der erste Rahmen
# der Gruppe Klein. Das Fertig-Fach fasst 7 × 6 Felder (42 Ringe mit je einem Feld).

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "jeweler-1"
const INPUT: String = "jeweler-1/ingots"
const OUTPUT: String = "jeweler-1/output"
const OUTPUT_SIZE: Vector2i = Vector2i(7, 6)


func _start(
	ingots: int = 0, output: Array[GridItemEntry] = [], loose: Dictionary[String, int] = {}
) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_jeweler", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	var input: Array[GridItemEntry] = []
	if ingots > 0:
		input.append(GridItemEntry.create("in-0", "ingot_copper", 0, 0, 0, false, ingots))
	holdings = holdings.with_container_entries(INPUT, input)
	holdings = holdings.with_container_entries(OUTPUT, output)
	holdings = SaveFixture.holdings_with(loose, game_content, holdings)
	start_game_with(base.with_holdings(holdings))


## Ein Ring auf jedem Feld: das Fertig-Fach ist voll.
func _full_output() -> Array[GridItemEntry]:
	var output: Array[GridItemEntry] = []
	for row in OUTPUT_SIZE.y:
		for column in OUTPUT_SIZE.x:
			output.append(
				GridItemEntry.create("ring-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	return output


func _open() -> JewelerWindowContent:
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var manager := grids.get_node("%WindowManager") as InventoryWindowManager
	var window := manager.get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as JewelerWindowContent


func _button(content: JewelerWindowContent, button_name: String) -> Button:
	return content.get_node("%" + button_name) as Button


func _summary_title(content: JewelerWindowContent) -> String:
	return (content.get_node("%Summary") as RecipeInfo).get_title_text()


func _open_picker(content: JewelerWindowContent) -> RecipePicker:
	_button(content, "PickRecipeButton").pressed.emit()
	return content.get_recipe_picker()


func test_the_head_row_has_only_the_encyclopedia_on_the_right_and_no_skill_line() -> void:
	_start()
	var content := _open()

	var encyclopedia := content.get_node("%EncyclopediaButton") as EncyclopediaButton
	var head := encyclopedia.get_parent()
	assert_null(content.get_node_or_null("%SkillLine"), "kein Level, kein XP-Balken")
	assert_eq(content.find_children("*", "ProgressBar", true, false).size(), 0)
	assert_eq(head.get_child_count(), 1)
	assert_eq((head as BoxContainer).alignment, BoxContainer.ALIGNMENT_END, "ganz rechts")
	assert_eq(head.get_index(), 0, "die Zeile bleibt die oberste")
	assert_eq(encyclopedia.page, InfoSection.Category.JEWELCRAFTING)


func test_an_empty_jeweler_says_what_to_do_next() -> void:
	_start()
	var content := _open()

	assert_eq(
		(content.get_node("%InfoLabel") as Label).text,
		"Der Juwelier ist leer – „Barren einfüllen“ holt deine Barren aus Lager und Taschen."
	)


func test_with_ingots_the_info_line_counts_them() -> void:
	_start(10)
	var content := _open()

	assert_eq((content.get_node("%InfoLabel") as Label).text, "Beim Juwelier: 10 Barren")


func test_the_first_craftable_recipe_is_chosen_and_craft_names_the_ingots() -> void:
	# 10 Barren reichen nicht für den Keilrahmen (20), aber für die Fassung.
	_start(10)
	var content := _open()

	assert_eq(_summary_title(content), "Fassung")
	assert_false(_button(content, "CraftButton").disabled)
	assert_eq(_button(content, "CraftButton").text, "Herstellen · 10 Barren")


func test_without_ingots_the_first_unlocked_recipe_is_shown_and_craft_names_why() -> void:
	_start()
	var content := _open()

	assert_eq(_summary_title(content), "Kupferner Keilrahmen", "nie ein leerer Detailbereich")
	assert_true(_button(content, "CraftButton").disabled)
	assert_eq(_button(content, "CraftButton").text, "Nicht genug Barren beim Juwelier")


func test_until_the_player_chooses_the_choice_follows_the_ingots() -> void:
	_start(5, [], {"ingot_copper": 5})
	var content := _open()
	assert_eq(_summary_title(content), "Kupferner Keilrahmen", "noch nichts herstellbar")
	assert_true(_button(content, "CraftButton").disabled)

	_button(content, "FillButton").pressed.emit()

	assert_eq(_summary_title(content), "Fassung")
	assert_false(_button(content, "CraftButton").disabled, "jetzt herstellbar")


func test_the_chosen_recipe_stays_after_crafting() -> void:
	_start(30)
	var content := _open()
	for card in _open_picker(content).get_cards():
		if card.get_recipe_id() == "craft_copper_setting_frame":
			card.choose()

	_button(content, "CraftButton").pressed.emit()

	assert_eq(_summary_title(content), "Fassung")


func test_craft_is_the_only_main_action_and_stands_on_the_right() -> void:
	_start(10)
	var content := _open()

	var craft_button := _button(content, "CraftButton")
	var row := craft_button.get_parent()
	assert_eq(row.name, &"ButtonRow")
	assert_eq(row.get_child(row.get_child_count() - 1), craft_button)
	var primaries: Array[String] = []
	for button: Button in row.get_children().filter(
		func(node: Node) -> bool: return node is Button
	):
		if button.theme_type_variation == &"PrimaryButton":
			primaries.append(button.name)
	assert_eq(primaries, ["CraftButton"] as Array[String])
	var info_button := content.get_node("ButtonRow/QualityInfoButton") as InfoButton
	var imprint_button := content.get_node("ButtonRow/ImprintButton") as Button
	assert_lt(info_button.get_index(), craft_button.get_index() - 1, "links, vor dem Abstand")
	assert_lt(imprint_button.get_index(), craft_button.get_index() - 1, "links, vor dem Abstand")


func test_a_disabled_empty_button_names_its_reason() -> void:
	_start(10)
	var content := _open()

	assert_true(_button(content, "EmptyButton").disabled)
	assert_eq(_button(content, "EmptyButton").tooltip_text, "Das Fertig-Fach ist leer")


func test_a_full_output_stands_in_the_main_button() -> void:
	_start(20, _full_output())
	var content := _open()

	assert_true(_button(content, "CraftButton").disabled)
	assert_eq(_button(content, "CraftButton").text, "Fertig-Fach voll – erst leeren")
	assert_eq(_button(content, "EmptyButton").tooltip_text, "")


func test_the_focus_starts_on_crafting_when_it_works() -> void:
	_start(10)
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "CraftButton"))


func test_the_focus_starts_on_filling_when_the_jeweler_is_empty() -> void:
	_start()
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "FillButton"))


func test_the_focus_starts_on_emptying_when_the_output_is_full() -> void:
	_start(20, _full_output())
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "EmptyButton"))


func test_the_picker_focuses_the_chosen_recipe() -> void:
	_start(10)
	var content := _open()

	var picker := _open_picker(content)
	await wait_frames(2)

	var focused := picker.get_viewport().gui_get_focus_owner() as RecipeCard
	assert_not_null(focused, "eine Karte hat den Fokus")
	assert_eq(focused.get_recipe_id(), "craft_copper_setting_frame", "die vorgewählte")

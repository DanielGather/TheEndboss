extends BagUiTestCase

# Neu (PRD GUI-Untermenüs P5, Stationsrahmen aus P4): Oben die Berufszeile und rechts daneben der
# Enzyklopädie-Knopf; das erste herstellbare Rezept ist vorgewählt (nie ein leerer Detailbereich);
# eine leere Schmiede sagt, was zu tun ist; unten links die Nebenaktionen, rechts als einzige
# Hauptaktion "Schmieden · N Barren". Gesperrte Knöpfe nennen ihren Grund, und beim Öffnen liegt
# der Fokus auf dem sinnvollen nächsten Knopf. Die Rezeptübersicht ordnet jede Barren-Gruppe nach
# Ausrüstungsart, zeigt gesperrte Rezepte mit Schloss und lässt sich mit den Pfeiltasten durchgehen.
#
# Erwartete Werte aus den Configs: Kupferhut 3 Barren (+30 XP), Kupferstiefel 2 Barren, das
# Fertig-Fach fasst 4 × 4 Felder (vier Kupferhüte à 2 × 2), Eisenhelm ab Lvl 10.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const STATION: String = "forge-1"
const INPUT: String = "forge-1/ingots"
const OUTPUT: String = "forge-1/output"


func _start(
	ingots: int = 0, output: Array[GridItemEntry] = [], loose: Dictionary[String, int] = {}
) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_forge", 6, 2, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	var input: Array[GridItemEntry] = []
	if ingots > 0:
		input.append(GridItemEntry.create("in-0", "ingot_copper", 0, 0, 0, false, ingots))
	holdings = holdings.with_container_entries(INPUT, input)
	holdings = holdings.with_container_entries(OUTPUT, output)
	holdings = SaveFixture.holdings_with(loose, game_content, holdings)
	start_game_with(base.with_holdings(holdings))


## Vier Kupferhüte: das Fertig-Fach ist voll.
func _full_output() -> Array[GridItemEntry]:
	var output: Array[GridItemEntry] = []
	for hat_index in 4:
		output.append(
			GridItemEntry.create(
				"hat-%d" % hat_index, "iron_hat", (hat_index % 2) * 2, (hat_index / 2) * 2, 0
			)
		)
	return output


func _open() -> ForgeWindowContent:
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var manager := grids.get_node("%WindowManager") as InventoryWindowManager
	var window := manager.get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as ForgeWindowContent


func _button(content: ForgeWindowContent, button_name: String) -> Button:
	return content.get_node("%" + button_name) as Button


func _summary_title(content: ForgeWindowContent) -> String:
	return (content.get_node("%Summary") as RecipeInfo).get_title_text()


func _open_picker(content: ForgeWindowContent) -> RecipePicker:
	_button(content, "PickRecipeButton").pressed.emit()
	return content.get_recipe_picker()


func _card_subtitle(card: RecipeCard) -> String:
	return (card.get_node("%Info").get_node("%SubtitleLabel") as Label).text


func test_the_head_row_has_the_skill_and_the_encyclopedia_on_the_right() -> void:
	_start()
	var content := _open()

	var encyclopedia := content.get_node("%EncyclopediaButton") as EncyclopediaButton
	var head := encyclopedia.get_parent()
	assert_eq(head, content.get_node("%SkillLine").get_parent(), "eine Zeile")
	assert_eq(head.get_child(head.get_child_count() - 1), encyclopedia, "ganz rechts")
	assert_eq(encyclopedia.page, InfoSection.Category.SMITHING)


func test_an_empty_forge_says_what_to_do_next() -> void:
	_start()
	var content := _open()

	assert_eq(
		(content.get_node("%InfoLabel") as Label).text,
		"Die Schmiede ist leer – „Barren einfüllen“ holt deine Barren aus Lager und Taschen."
	)


func test_the_first_craftable_recipe_is_chosen_and_forge_names_the_ingots() -> void:
	_start(10)
	var content := _open()

	assert_eq(_summary_title(content), "Kupferhut")
	assert_false(_button(content, "ForgeButton").disabled)
	assert_eq(_button(content, "ForgeButton").text, "Schmieden · 3 Barren")


func test_with_few_ingots_the_first_recipe_they_suffice_for_is_chosen() -> void:
	_start(2)
	var content := _open()

	assert_eq(_summary_title(content), "Kupferstiefel")
	assert_false(_button(content, "ForgeButton").disabled)


func test_without_ingots_the_first_unlocked_recipe_is_shown_and_forge_names_why() -> void:
	_start()
	var content := _open()

	assert_eq(_summary_title(content), "Kupferhut", "nie ein leerer Detailbereich")
	assert_true(_button(content, "ForgeButton").disabled)
	assert_eq(_button(content, "ForgeButton").text, "Nicht genug Barren in der Schmiede")


func test_until_the_player_chooses_the_choice_follows_the_ingots() -> void:
	_start(0, [], {"ingot_copper": 2})
	var content := _open()
	assert_eq(_summary_title(content), "Kupferhut")

	_button(content, "FillButton").pressed.emit()

	assert_eq(_summary_title(content), "Kupferstiefel", "jetzt schmiedbar")
	assert_false(_button(content, "ForgeButton").disabled)


func test_the_chosen_recipe_stays_after_forging() -> void:
	_start(10)
	var content := _open()
	for card in _open_picker(content).get_cards():
		if card.get_recipe_id() == "craft_copper_boots":
			card.choose()

	_button(content, "ForgeButton").pressed.emit()

	assert_eq(_summary_title(content), "Kupferstiefel")


func test_forge_is_the_only_main_action_and_stands_on_the_right() -> void:
	_start(10)
	var content := _open()

	var forge_button := _button(content, "ForgeButton")
	var row := forge_button.get_parent()
	assert_eq(row.name, &"ButtonRow")
	assert_eq(row.get_child(row.get_child_count() - 1), forge_button)
	var primaries: Array[String] = []
	for button: Button in row.get_children().filter(
		func(node: Node) -> bool: return node is Button
	):
		if button.theme_type_variation == &"PrimaryButton":
			primaries.append(button.name)
	assert_eq(primaries, ["ForgeButton"] as Array[String])
	var info_button := content.get_node("ButtonRow/QualityInfoButton") as InfoButton
	assert_lt(info_button.get_index(), forge_button.get_index() - 1, "links, vor dem Abstand")


func test_a_disabled_empty_button_names_its_reason() -> void:
	_start(10)
	var content := _open()

	assert_true(_button(content, "EmptyButton").disabled)
	assert_eq(_button(content, "EmptyButton").tooltip_text, "Das Fertig-Fach ist leer")


func test_a_full_output_stands_in_the_main_button() -> void:
	_start(10, _full_output())
	var content := _open()

	assert_true(_button(content, "ForgeButton").disabled)
	assert_eq(_button(content, "ForgeButton").text, "Fertig-Fach voll – erst leeren")
	assert_eq(_button(content, "EmptyButton").tooltip_text, "")


func test_the_focus_starts_on_forging_when_it_works() -> void:
	_start(10)
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "ForgeButton"))


func test_the_focus_starts_on_filling_when_the_forge_is_empty() -> void:
	_start()
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "FillButton"))


func test_the_focus_starts_on_emptying_when_the_output_is_full() -> void:
	_start(10, _full_output())
	var content := _open()
	await wait_frames(2)

	assert_eq(content.get_viewport().gui_get_focus_owner(), _button(content, "EmptyButton"))


func test_the_picker_orders_each_ingot_group_by_slot() -> void:
	_start()
	var content := _open()

	var recipe_ids: Array[String] = []
	for card in _open_picker(content).get_cards():
		recipe_ids.append(card.get_recipe_id())

	assert_eq(
		recipe_ids,
		(
			[
				"craft_iron_hat",
				"craft_iron_shoulders",
				"craft_copper_gloves",
				"craft_copper_legs",
				"craft_copper_boots",
				"craft_copper_staff",
				"craft_iron_helmet",
				"craft_iron_pauldrons",
				"craft_iron_gloves",
				"craft_iron_greaves",
				"craft_iron_boots",
				"craft_iron_staff_resonance",
				"craft_iron_staff_volley",
			]
			as Array[String]
		)
	)


func test_a_card_names_the_slot_and_a_locked_one_shows_the_lock() -> void:
	_start()
	var content := _open()

	var subtitles: Dictionary[String, String] = {}
	for card in _open_picker(content).get_cards():
		subtitles[card.get_recipe_id()] = _card_subtitle(card)

	assert_eq(subtitles["craft_iron_hat"], "Kopf · 3 Barren · +30 XP")
	assert_eq(subtitles["craft_iron_helmet"], "Kopf · 🔒 ab Lvl 10 · 3 Barren")


func test_the_picker_focuses_the_chosen_recipe_and_arrows_reach_the_next() -> void:
	_start(2)
	var content := _open()

	var picker := _open_picker(content)
	await wait_frames(2)

	var focused := picker.get_viewport().gui_get_focus_owner() as RecipeCard
	assert_not_null(focused, "eine Karte hat den Fokus")
	assert_eq(focused.get_recipe_id(), "craft_copper_boots", "die vorgewählte")
	var neighbour := focused.find_valid_focus_neighbor(SIDE_RIGHT) as RecipeCard
	assert_not_null(neighbour, "Pfeil rechts erreicht die nächste Karte")
	assert_true(neighbour.is_choosable())
	assert_true((picker.find_child("Scroll", true, false) as ScrollContainer).follow_focus)


func test_the_lock_line_of_a_locked_card_stays_readable() -> void:
	# G8: Die Karte wird nicht als Ganzes blass; Form, Name und Werte schon, die Zeile mit Schloss
	# und Level bleibt voll deckend in heller Schrift.
	_start()
	var content := _open()

	var locked_card: RecipeCard = null
	for card in _open_picker(content).get_cards():
		if card.get_recipe_id() == "craft_iron_helmet":
			locked_card = card
	var info := locked_card.get_node("%Info") as RecipeInfo
	var subtitle := info.get_node("%SubtitleLabel") as Label

	assert_eq(locked_card.modulate.a, 1.0, "die Karte selbst bleibt deckend")
	assert_eq(subtitle.modulate.a, 1.0)
	assert_eq(subtitle.theme_type_variation, &"InventoryLockedLabel")
	assert_lt((info.get_node("%TitleLabel") as Label).modulate.a, 1.0, "der Rest ist blass")

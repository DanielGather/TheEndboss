extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P2): Der Reiter Kaufen ist in Gruppen geteilt; die Gruppe ergibt sich aus
# der Art der Ware. Seit dem Shop-Umbau (07.12.) wählt eine Kategorie-Leiste (Taschen,
# Verbrauchsgüter, Materialien, Runen) die sichtbare Gruppe, und der Händler hat nur noch drei
# Starter-Runen. Eine Rune heißt einzeilig nach ihrer Wirkung, die Stufe steht als Plakette
# daneben. Jeder Reiter hat seinen Einleitungssatz, Goldstand und Enzyklopädie-Knopf stehen in der
# Kopfzeile, und Karten in einer Zeile sind gleich hoch.
#
# Erwartete Werte aus `shop_config.tres`: 3 Taschen, 3 Verbrauchsgüter und 3 Runen der Stufe 1
# (Durchbohren, Schnelle Geschosse, Schwere Glut); der Lederrucksack kostet 1.500 Gold. Mehr als
# `max_cards_per_row` Karten einer Gruppe brechen um. Knochenstaub (die Gruppe Materialien) gibt es
# seit Item-Umbau Teil 2, Etappe 3 nicht mehr; leere Gruppen zeigt der Laden nicht.

const PanelScene = preload("res://src/features/shop/shop_panel.tscn")


func _build(gold: int) -> ShopPanel:
	var save_data := new_character_with_inventory({})
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_economy(EconomyState.create(gold))
		)
	)
	return add_child_autofree(PanelScene.instantiate()) as ShopPanel


func _text(node: Node, unique_name: String) -> String:
	return str(node.get_node("%" + unique_name).get(&"text"))


func _ui() -> ShopUiConfig:
	return load("res://src/config/economy/shop_ui_config.tres") as ShopUiConfig


func test_the_offers_stand_in_three_categories_with_a_tab_each() -> void:
	# Seit dem Shop-Umbau (07.12.): eine Kategorie-Leiste über den Waren, sichtbar ist nur die
	# gewählte Kategorie; 3 Taschen, 3 Verbrauchsgüter und die 3 Starter-Runen.
	var panel := _build(0)
	var category_tabs := panel.get_node("%CategoryTabs") as UiTabs

	assert_eq(panel.get_group_titles(), ["Taschen", "Verbrauchsgüter", "Runen"] as Array[String])
	var titles: Array[String] = []
	for button in category_tabs.get_tab_buttons():
		titles.append(button.text)
	assert_eq(titles, panel.get_group_titles())
	var sizes: Array[int] = []
	for group_index in 3:
		sizes.append(panel.get_group_cards(group_index).size())
	assert_eq(sizes, [3, 3, 3] as Array[int])
	assert_eq(_visible_groups(panel), [0] as Array[int], "anfangs die Taschen")

	category_tabs.get_tab_buttons()[2].pressed.emit()

	assert_eq(_visible_groups(panel), [2] as Array[int])
	assert_eq(panel.get_cards().size(), 9, "auch verdeckte Karten bleiben aktuell")


func _visible_groups(panel: ShopPanel) -> Array[int]:
	var shown: Array[int] = []
	for group: Control in panel.get_node("%Groups").get_children():
		if group.visible:
			shown.append(group.get_index())
	return shown


func test_no_group_is_wider_than_three_cards() -> void:
	# Fünf Karten nebeneinander (über 1500 Einheiten) liefen bei 130 % UI-Größe neben der Navigation
	# seitlich über den Rand; nach unten scrollt die Seite.
	var panel := _build(0)
	await wait_frames(3)

	var widest_allowed := 3 * _ui().card_width_px + 2 * 64
	for group_box: Control in panel.get_node("%Groups").get_children():
		assert_lte(group_box.get_combined_minimum_size().x, float(widest_allowed))
	assert_lt(panel.get_combined_minimum_size().x, 1280.0)


func test_a_rune_has_a_one_line_name_and_a_level_badge() -> void:
	var cards := _build(0).get_cards()

	var rune_card := cards[6]
	assert_eq(_text(rune_card, "NameLabel"), "Durchbohren")
	assert_true((rune_card.get_node("%LevelBadge") as Control).visible)
	assert_eq(_text(rune_card, "LevelBadge"), "Stufe 1")
	assert_false((cards[0].get_node("%LevelBadge") as Control).visible, "eine Tasche hat keine")


func test_a_rune_shows_no_text_but_explains_every_level_in_its_tooltip() -> void:
	# Seit dem Shop-Umbau (07.12.): Auf der Kachel einer Rune stehen nur Name, Stufe, Besitz und
	# Preis; was sie auf jeder Stufe tut, zeigt der Infokasten beim Darüberfahren.
	var cards := _build(0).get_cards()
	var rune_card := cards[6]
	assert_false((rune_card.get_node("%DescriptionLabel") as Control).visible)
	assert_true((cards[0].get_node("%DescriptionLabel") as Control).visible, "Tasche mit Text")
	assert_false(rune_card.tooltip_text.is_empty())
	assert_eq(cards[0].tooltip_text, "", "eine Tasche braucht keinen Infokasten")

	var tooltip := rune_card._make_custom_tooltip(rune_card.tooltip_text) as ItemTooltip
	add_child_autofree(tooltip)
	var tooltip_text := _all_label_texts(tooltip)
	var rune := game_content.runes.get_support_rune(&"pierce")
	for level in range(1, game_content.runes.config.max_level + 1):
		assert_string_contains(
			tooltip_text,
			"Stufe %d: %s" % [level, RuneTexts.describe_level(rune, level, game_content.runes.ui)]
		)


func test_the_tooltip_shows_over_the_whole_rune_tile() -> void:
	# Godot sucht den Infokasten vom Element unter der Maus aufwärts und hört an einem auf, das die
	# Maus festhält (STOP). Kein Teil der Kachel darf das, sonst gäbe es über Knopf oder Symbol keinen
	# Infokasten; der Knopf lässt die Maus durch und nimmt Klicks trotzdem an.
	var rune_card := _build(0).get_cards()[6]
	for part: Control in rune_card.find_children("*", "Control", true, false):
		assert_ne(part.mouse_filter, Control.MOUSE_FILTER_STOP, str(rune_card.get_path_to(part)))


func _all_label_texts(root: Node) -> String:
	var texts: PackedStringArray = []
	for label: Label in root.find_children("*", "Label", true, false):
		texts.append(label.text)
	return "\n".join(texts)


func test_the_missing_gold_is_formatted_like_a_price() -> void:
	var cards := _build(500).get_cards()

	assert_eq(_text(cards[2], "BuyButton"), "Es fehlen 1.000 Gold")


func test_every_tab_has_its_own_intro() -> void:
	var panel := _build(0)
	var tabs := panel.get_node("%Tabs") as UiTabs
	assert_eq(_text(panel, "IntroLabel"), _ui().buy_intro)
	assert_false(_ui().buy_intro.contains("Verkaufe"), "Kaufen spricht vom Kaufen")

	tabs.get_tab_buttons()[1].pressed.emit()
	assert_eq(_text(panel, "IntroLabel"), _ui().sell_intro)

	tabs.get_tab_buttons()[2].pressed.emit()
	assert_eq(_text(panel, "IntroLabel"), _ui().space_intro)


func test_gold_and_encyclopedia_stand_in_the_head_row() -> void:
	var panel := _build(0)
	var head := panel.get_node("%Tabs").get_parent()

	assert_eq(panel.get_node("%GoldDisplay").get_index(), panel.get_node("%Tabs").get_index() + 1)
	assert_eq(panel.get_node("%EncyclopediaButton").get_parent(), head)
	assert_eq(head.get_child(head.get_child_count() - 1), panel.get_node("%EncyclopediaButton"))


func test_cards_in_one_line_are_equally_high() -> void:
	# Seit dem Shop-Umbau (07.12.) je Kategorie, denn nur die gewählte steht im Layout.
	var panel := _build(0)
	var category_tabs := panel.get_node("%CategoryTabs") as UiTabs
	for group_index in panel.get_group_titles().size():
		category_tabs.get_tab_buttons()[group_index].pressed.emit()
		await wait_frames(3)

		var heights_by_line: Dictionary[float, float] = {}
		for card in panel.get_group_cards(group_index):
			var top := card.global_position.y
			var height: float = heights_by_line.get(top, card.size.y)
			assert_eq(card.size.y, height, card.get_node("%NameLabel").get(&"text"))
			heights_by_line[top] = height

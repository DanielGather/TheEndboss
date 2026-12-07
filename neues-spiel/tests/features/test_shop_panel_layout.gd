extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P2): Der Reiter Kaufen ist in Gruppen mit Überschrift geteilt (Taschen,
# Für den nächsten Lauf, Schmiede, Fähigkeiten); die Gruppe ergibt sich aus der Art der Ware. Eine
# Rune heißt einzeilig nach ihrer Wirkung, die Stufe steht als Plakette daneben. Jeder Reiter hat
# seinen Einleitungssatz, Goldstand und Enzyklopädie-Knopf stehen in der Kopfzeile, und Karten in
# einer Zeile sind gleich hoch.
#
# Erwartete Werte aus `shop_config.tres`: 3 Taschen, 3 Verbrauchsgüter, 8 Runen der
# Stufe 1 (seit PRD Elemente und Zustände 7 mit den zwei Wechsel-Runen, seit PRD Kettenblitz/
# Pulsschlag 6 mit Verzweigung, Ausdehnung und Blutmagie) und die Fertigkeits-Runen Kettenblitz und
# Pulsschlag; der Lederrucksack kostet. Knochenstaub (die Gruppe Materialien) gibt es seit Item-Umbau
# Teil 2, Etappe 3 nicht mehr; leere Gruppen zeigt der Laden nicht.
# 1.500 Gold. Mehr als `max_cards_per_row` Karten einer Gruppe brechen um.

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


func test_the_offers_stand_in_three_groups_with_headings() -> void:
	var panel := _build(0)

	assert_eq(
		panel.get_group_titles(),
		["TASCHEN", "FÜR DEN NÄCHSTEN LAUF", "FÄHIGKEITEN"] as Array[String]
	)
	var sizes: Array[int] = []
	for group_index in 3:
		sizes.append(panel.get_group_cards(group_index).size())
	# Fähigkeiten: seit PRD Zauber, Auslöser, Runenwörter 4.1 mit der Fertigkeits-Rune Frostlanze.
	# Seit Etappe 2 mit dem Glutstrahl, seit Etappe 3 mit den Glutgeistern, Rudel und Opferglut, seit
	# Etappe 4 mit Runenmine und Kettenzündung, seit Etappe 11 mit den fünf Auslöser-Runen.
	assert_eq(sizes, [3, 3, 22] as Array[int])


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
	# Seit Etappe 11 die Auslöser-Runen hinter der Kettenzündung, ebenso mit Plakette.
	assert_eq(_text(cards[17], "NameLabel"), "Krit-Auslöser")
	assert_eq(_text(cards[17], "LevelBadge"), "Stufe 1")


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
	var panel := _build(0)
	await wait_frames(3)

	var heights_by_line: Dictionary[float, float] = {}
	for card in panel.get_cards():
		var top := card.global_position.y
		var height: float = heights_by_line.get(top, card.size.y)
		assert_eq(card.size.y, height, card.get_node("%NameLabel").get(&"text"))
		heights_by_line[top] = height

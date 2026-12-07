extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Gold 4, Etappe 4): die Shop-Seite mit den Reitern Kaufen und Verkaufen.

const PanelScene = preload("res://src/features/shop/shop_panel.tscn")


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.GOLD_SPENT])


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _build(gold: int) -> ShopPanel:
	var save_data := new_character_with_inventory({})
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_economy(EconomyState.create(gold))
		)
	)
	return add_child_autofree(PanelScene.instantiate()) as ShopPanel


func _text(card: Control, unique_name: String) -> String:
	return str(card.get_node("%" + unique_name).get(&"text"))


func test_every_offer_has_a_card() -> void:
	var panel := _build(450)
	var cards := panel.get_cards()

	assert_eq(cards.size(), game_content.shop_config.offers.size())
	assert_eq(_text(cards[0], "NameLabel"), "Erzbeutel")
	assert_eq(_text(cards[0], "OwnedLabel"), "Im Besitz: 0 / 2")
	assert_string_contains(_text(cards[0], "DescriptionLabel"), "Innen 5×4 Felder.")
	assert_eq(_text(cards[0], "BuyButton"), "Kaufen · 400 Gold")
	assert_eq(_text(cards[6], "NameLabel"), "Durchbohren", "nach den Verbrauchsgütern die Runen")


func test_what_is_too_expensive_is_locked_and_says_why() -> void:
	var cards := _build(280).get_cards()

	assert_true((cards[0].get_node("%BuyButton") as Button).disabled)
	assert_eq(_text(cards[0], "BuyButton"), "Es fehlen 120 Gold", "der Grund steht im Knopf")
	assert_false((cards[3].get_node("%BuyButton") as Button).disabled)
	assert_eq(_text(cards[3], "BuyButton"), "Kaufen · 60 Gold")


func test_buying_takes_the_gold_and_says_so() -> void:
	var panel := _build(850)
	var card := panel.get_cards()[0]

	(card.get_node("%BuyButton") as Button).pressed.emit()

	assert_eq(GameState.get_gold_amount(), 450)
	assert_eq(_text(panel, "MessageLabel"), "Gekauft: Erzbeutel (−400 Gold)")
	assert_eq(_text(card, "OwnedLabel"), "Im Besitz: 1 / 2")
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.GOLD_SPENT), 1)
	assert_eq(repository.saved_documents.size(), 1)

	(card.get_node("%BuyButton") as Button).pressed.emit()
	assert_eq(_text(card, "BuyButton"), "Mehr als 2 kannst du nicht besitzen")


func test_buying_a_consumable_is_announced() -> void:
	var panel := _build(60)
	watch_signals(GameState)

	(panel.get_cards()[3].get_node("%BuyButton") as Button).pressed.emit()

	assert_signal_emitted(GameState, "consumables_changed")
	assert_eq(_text(panel.get_cards()[3], "OwnedLabel"), "Im Besitz: 1")


func test_the_tabs_switch_between_buying_and_selling() -> void:
	var panel := _build(0)
	var buy_page := panel.get_node("%BuyPage") as Control
	var sell_page := panel.get_node("%SellPage") as BulkSalvageContent
	assert_true(buy_page.visible)
	assert_false(sell_page.visible)

	(panel.get_node("%Tabs") as UiTabs).get_tab_buttons()[1].pressed.emit()

	assert_false(buy_page.visible)
	assert_true(sell_page.visible)
	assert_false(sell_page.shows_salvage)


func test_the_space_tab_grows_storage_and_bags() -> void:
	var panel := _build(1000)
	(panel.get_node("%Tabs") as UiTabs).get_tab_buttons()[2].pressed.emit()
	assert_true((panel.get_node("%SpacePage") as Control).visible)
	var storage_card := panel.get_space_cards()[0]
	assert_eq(_text(storage_card, "NameLabel"), "Lager")
	assert_eq(_text(storage_card, "LevelLabel"), "Ausbau 0 / 5")
	assert_eq(_text(storage_card, "SizeLabel"), "12 × 12 → 12 × 13 Felder")
	assert_eq(_text(storage_card, "UpgradeButton"), "Ausbauen · 300 Gold")

	(storage_card.get_node("%UpgradeButton") as Button).pressed.emit()

	assert_eq(_text(panel, "MessageLabel"), "Vergrößert: Lager (−300 Gold)")
	assert_eq(_text(storage_card, "SizeLabel"), "12 × 13 → 12 × 14 Felder")
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.GOLD_SPENT), 1)


func test_a_new_bag_can_be_grown_and_a_full_one_says_so() -> void:
	var panel := _build(4000)
	(panel.get_cards()[0].get_node("%BuyButton") as Button).pressed.emit()
	assert_eq(panel.get_space_cards().size(), 2)
	var bag_card := panel.get_space_cards()[1]
	assert_eq(_text(bag_card, "SizeLabel"), "5 × 4 → 5 × 5 Felder")

	for level in 3:
		(bag_card.get_node("%UpgradeButton") as Button).pressed.emit()

	assert_eq(_text(bag_card, "SizeLabel"), "5 × 7 Felder")
	assert_eq(_text(bag_card, "UpgradeButton"), "Voll ausgebaut")
	assert_true((bag_card.get_node("%UpgradeButton") as Button).disabled)
	assert_eq(GameState.get_gold_amount(), 1000)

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
	assert_eq(_text(cards[0], "BuyButton"), "Kaufen (400 Gold)")
	assert_eq(_text(cards[6], "NameLabel"), "5× " + game_content.get_display_name("bone_dust"))


func test_what_is_too_expensive_is_locked_and_says_why() -> void:
	var cards := _build(280).get_cards()

	assert_true((cards[0].get_node("%BuyButton") as Button).disabled)
	assert_eq(_text(cards[0], "BlockedLabel"), "Es fehlen 120 Gold.")
	assert_false((cards[3].get_node("%BuyButton") as Button).disabled)
	assert_eq(_text(cards[3], "BlockedLabel"), "")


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
	assert_eq(_text(card, "BlockedLabel"), "Mehr als 2 kannst du nicht besitzen.")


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

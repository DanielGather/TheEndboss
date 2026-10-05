extends GutTest

# Portiert aus BossLootChoice.test.ts (TheIdle), 4 Tests. Die Referenz rendert die Komponente zu
# HTML (`renderToStaticMarkup`) und prüft den Text; hier ist es eine Szene (`BossLootChoice`), und
# die Tests prüfen ihre Knoten. Der Baustein kennt den `GameState` nicht: Er zeigt ein
# `BossLootOffer` (Zustand der Domain: choosing, claiming, failed, claimed) und meldet die Wahl mit
# `item_chosen(item_id)`.
#
# Referenz-Tests: (1) zeigt die angebotenen Items mit Name und Ausrüstungsart und je einen
# Auswählen-Knopf, keiner gesperrt; (2) sperrt die Knöpfe, solange abgeholt wird; (3) zeigt den
# Fehler und lässt die Auswahl offen (z. B. volles Lager); (4) zeigt nach dem Abholen nur noch,
# welches Item im Lager liegt. Die Zusätze unten prüfen Signal, Neuaufbau und ein Item, das keine
# Ausrüstung ist.

const BossLootChoiceScene = preload("res://src/features/boss_arena/boss_loot_choice.tscn")
const NO_SPACE_MESSAGE: String = "Im Lager ist kein Platz mehr für dieses Item."

var game_content: GameContent
var ui_config: BossEncounterUiConfig


func before_all() -> void:
	game_content = SaveFixture.load_content()
	ui_config = load("res://src/config/boss_encounter_ui_config.tres") as BossEncounterUiConfig


func _offer() -> BossLootOffer:
	var offered: Array[String] = ["warlock_helm", "warlock_ring"]
	return BossLootOffer.create(offered)


func _offer_in_phase(phase: BossLootOffer.Phase) -> BossLootOffer:
	var offer := _offer()
	if phase == BossLootOffer.Phase.CHOOSING:
		return offer
	offer.begin_claim("warlock_ring")
	if phase == BossLootOffer.Phase.FAILED:
		offer.finish_claim(Outcome.failure(ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE, NO_SPACE_MESSAGE))
	elif phase == BossLootOffer.Phase.CLAIMED:
		offer.finish_claim(Outcome.success())
	return offer


func _show(phase: BossLootOffer.Phase) -> BossLootChoice:
	var choice := add_child_autofree(BossLootChoiceScene.instantiate()) as BossLootChoice
	choice.show_offer(_offer_in_phase(phase), game_content)
	return choice


func _cards(choice: BossLootChoice) -> Array[BossLootCard]:
	var cards: Array[BossLootCard] = []
	for card in choice.get_node("%Cards").get_children():
		cards.append(card as BossLootCard)
	return cards


func _buttons(choice: BossLootChoice) -> Array[Button]:
	var buttons: Array[Button] = []
	for card in _cards(choice):
		buttons.append(card.get_node("%ChooseButton") as Button)
	return buttons


func _text_of(choice: BossLootChoice, node_name: String) -> String:
	return (choice.get_node("%" + node_name) as Label).text


func _is_visible(choice: BossLootChoice, node_name: String) -> bool:
	return (choice.get_node("%" + node_name) as Control).visible


# Referenz: "zeigt die angebotenen Items mit Name und Ausrüstungsart und je einen Auswählen-Knopf"


func test_it_shows_the_offered_items_with_name_and_slot_and_a_choose_button_each() -> void:
	var choice := _show(BossLootOffer.Phase.CHOOSING)

	var cards := _cards(choice)
	assert_eq(cards.size(), 2)
	assert_eq((cards[0].get_node("%NameLabel") as Label).text, "Warlock-Helm")
	assert_eq((cards[0].get_node("%SlotLabel") as Label).text, "Kopf")
	assert_eq((cards[1].get_node("%NameLabel") as Label).text, "Warlock-Ring")
	assert_eq((cards[1].get_node("%SlotLabel") as Label).text, "Ring")
	for button in _buttons(choice):
		assert_eq(button.text, "Auswählen")
		assert_false(button.disabled, "kein Knopf gesperrt")
	assert_eq(_text_of(choice, "PromptLabel"), "Wähle eine Beute:")
	assert_true(_is_visible(choice, "PromptLabel"))


# Referenz: "sperrt die Knöpfe, solange der Server abholt"


func test_it_locks_the_buttons_while_the_item_is_being_claimed() -> void:
	var choice := _show(BossLootOffer.Phase.CLAIMING)

	var buttons := _buttons(choice)
	assert_eq(buttons.size(), 2)
	for button in buttons:
		assert_true(button.disabled)


# Referenz: "zeigt den Fehler und lässt die Auswahl offen (z. B. volles Lager)"


func test_it_shows_the_error_and_keeps_the_choice_open() -> void:
	var choice := _show(BossLootOffer.Phase.FAILED)

	assert_true(_is_visible(choice, "ErrorLabel"))
	assert_eq(_text_of(choice, "ErrorLabel"), NO_SPACE_MESSAGE)
	var buttons := _buttons(choice)
	assert_eq(buttons.size(), 2, "beide Items stehen weiter zur Wahl")
	for button in buttons:
		assert_eq(button.text, "Auswählen")
		assert_false(button.disabled, "nach dem Fehler darf wieder gewählt werden")


# Referenz: "zeigt nach dem Abholen nur noch, welches Item im Lager liegt"


func test_after_the_claim_it_shows_only_which_item_lies_in_the_storage() -> void:
	var choice := _show(BossLootOffer.Phase.CLAIMED)

	assert_true(_is_visible(choice, "ClaimedLabel"))
	assert_eq(_text_of(choice, "ClaimedLabel"), "Warlock-Ring liegt jetzt im Lager.")
	assert_eq(_cards(choice).size(), 0, "kein Auswählen mehr")
	assert_false(_is_visible(choice, "PromptLabel"))
	assert_false(_is_visible(choice, "ErrorLabel"))


# Zusätze: Hinweise und Meldungen je Zustand


func test_while_choosing_there_is_no_error_no_note_and_no_claimed_text() -> void:
	var choice := _show(BossLootOffer.Phase.CHOOSING)

	assert_false(_is_visible(choice, "ErrorLabel"))
	assert_false(_is_visible(choice, "NoteLabel"))
	assert_false(_is_visible(choice, "ClaimedLabel"))


func test_after_a_failure_a_note_says_how_long_the_choice_stays_open() -> void:
	var choice := _show(BossLootOffer.Phase.FAILED)

	assert_true(_is_visible(choice, "NoteLabel"))
	assert_eq(_text_of(choice, "NoteLabel"), ui_config.claim_failed_note)


func test_the_error_shown_is_the_message_of_the_failed_claim_not_a_fixed_text() -> void:
	var offer := _offer()
	offer.begin_claim("warlock_ring")
	offer.finish_claim(Outcome.failure(ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE, "Anderer Fehler."))
	var choice := add_child_autofree(BossLootChoiceScene.instantiate()) as BossLootChoice

	choice.show_offer(offer, game_content)

	assert_eq(_text_of(choice, "ErrorLabel"), "Anderer Fehler.")


# Zusätze: Wahl und Neuaufbau


func test_pressing_a_button_reports_the_item_of_its_card() -> void:
	var choice := _show(BossLootOffer.Phase.CHOOSING)
	watch_signals(choice)

	_buttons(choice)[1].pressed.emit()

	assert_signal_emit_count(choice, "item_chosen", 1)
	assert_signal_emitted_with_parameters(choice, "item_chosen", ["warlock_ring"])


func test_showing_the_next_state_of_the_offer_rebuilds_the_cards_instead_of_adding_more() -> void:
	var choice := add_child_autofree(BossLootChoiceScene.instantiate()) as BossLootChoice
	var offer := _offer()

	choice.show_offer(offer, game_content)
	offer.begin_claim("warlock_helm")
	choice.show_offer(offer, game_content)
	offer.finish_claim(Outcome.failure(ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE, NO_SPACE_MESSAGE))
	choice.show_offer(offer, game_content)

	assert_eq(_cards(choice).size(), 2)
	var all_cards := choice.find_children("*", "BossLootCard", true, false)
	assert_eq(all_cards.size(), 2, "keine alte Karte hängt mehr im Baum")


func test_after_a_failure_the_claimed_state_replaces_the_error() -> void:
	var choice := add_child_autofree(BossLootChoiceScene.instantiate()) as BossLootChoice
	var offer := _offer()
	offer.begin_claim("warlock_ring")
	offer.finish_claim(Outcome.failure(ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE, NO_SPACE_MESSAGE))
	choice.show_offer(offer, game_content)

	offer.begin_claim("warlock_helm")
	offer.finish_claim(Outcome.success())
	choice.show_offer(offer, game_content)

	assert_false(_is_visible(choice, "ErrorLabel"))
	assert_false(_is_visible(choice, "NoteLabel"))
	assert_eq(_text_of(choice, "ClaimedLabel"), "Warlock-Helm liegt jetzt im Lager.")


func test_a_claimed_item_without_a_definition_is_shown_by_its_id() -> void:
	# `?.name ?? itemId` der Referenz.
	var offered: Array[String] = ["no_such_item"]
	var offer := BossLootOffer.create(offered)
	offer.begin_claim("no_such_item")
	offer.finish_claim(Outcome.success())
	var choice := add_child_autofree(BossLootChoiceScene.instantiate()) as BossLootChoice

	choice.show_offer(offer, game_content)

	assert_eq(_text_of(choice, "ClaimedLabel"), "no_such_item liegt jetzt im Lager.")


func test_an_item_that_is_not_equipment_gets_no_card_and_is_logged() -> void:
	# Nach `GameContent.validate()` unmöglich (die Beute besteht aus Ausrüstung); die Referenz
	# überspringt solche Items still, hier steht der Grund im Log.
	var offered: Array[String] = ["ingot_copper", "warlock_ring"]
	var choice := add_child_autofree(BossLootChoiceScene.instantiate()) as BossLootChoice

	choice.show_offer(BossLootOffer.create(offered), game_content)

	assert_eq(_cards(choice).size(), 1)
	assert_push_error("ingot_copper")

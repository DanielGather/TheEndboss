extends BossResultScreenTestCase

# Neu, ohne TS-Vorlage: In TheIdle hält `useBossLootOffer` die Auswahl und ruft `claimBossLoot` des
# Stores (Server); `BossMinigamePanel` setzt beides zusammen. Hier setzt `BossResultScreen` die
# Auswahl (`BossLootChoice`, Zustand `BossLootOffer`) und den echten Autoload `GameState`
# zusammen: Die Wahl holt das Item mit `GameState.claim_boss_loot` ab (Instanz `boss-loot-<n>`
# ins Lager, Zähler hoch, der `SaveService` speichert), und das Ergebnis geht an den Zustand der
# Auswahl: Erfolg ist `claimed`, ein Fehlschlag (volles Lager, BOSS_LOOT_NO_STORAGE_SPACE) lässt
# die Auswahl offen (`failed`, die Meldung der Domain ist zu sehen). Wer die Auswahl verlässt,
# verliert sie (Frage in `PLAN.md`).


func _screen_with_offer() -> BossResultScreen:
	var screen := build_screen()
	screen.show_victory(WARLOCK, build_offer())
	return screen


# Abholen


func test_choosing_an_item_puts_it_into_the_storage() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _screen_with_offer()

	card_buttons(screen)[1].pressed.emit()

	var storage := GameState.save_data.storage_grid
	assert_eq(storage[-1].instance_id, "boss-loot-0")
	assert_eq(storage[-1].item_id, "warlock_ring")
	assert_eq(GameState.save_data.boss_loot_claim_count, 1)


func test_choosing_the_other_item_puts_that_one_into_the_storage() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _screen_with_offer()

	card_buttons(screen)[0].pressed.emit()

	assert_eq(GameState.save_data.storage_grid[-1].item_id, "warlock_helm")


func test_the_choice_is_saved_once_by_the_save_service() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _screen_with_offer()

	card_buttons(screen)[1].pressed.emit()

	assert_eq(repository.saved_documents.size(), 1)
	assert_eq(repository.saved_documents[0], GameState.save_data.to_dict())


func test_after_the_claim_the_screen_says_which_item_lies_in_the_storage() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _screen_with_offer()

	card_buttons(screen)[1].pressed.emit()

	assert_eq(screen.get_offer().get_phase(), BossLootOffer.Phase.CLAIMED)
	assert_eq(
		(choice_of(screen).get_node("%ClaimedLabel") as Label).text,
		"Warlock-Ring liegt jetzt im Lager."
	)
	assert_eq(card_buttons(screen).size(), 0, "kein zweites Auswählen")


func test_the_buttons_back_and_retry_stay_after_the_claim() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _screen_with_offer()

	card_buttons(screen)[1].pressed.emit()

	assert_true(button_of(screen, "RetryButton").is_visible_in_tree())
	assert_true(button_of(screen, "BackButton").is_visible_in_tree())


# Volles Lager


func test_a_full_storage_keeps_the_choice_open_and_shows_the_message() -> void:
	start_game_with_full_storage()
	var screen := _screen_with_offer()

	card_buttons(screen)[0].pressed.emit()

	assert_eq(screen.get_offer().get_phase(), BossLootOffer.Phase.FAILED)
	assert_eq(
		(choice_of(screen).get_node("%ErrorLabel") as Label).text,
		"Im Lager ist kein Platz mehr für dieses Item."
	)
	var buttons := card_buttons(screen)
	assert_eq(buttons.size(), 2, "beide Items stehen weiter zur Wahl")
	for button in buttons:
		assert_false(button.disabled)


func test_a_failed_claim_changes_nothing_and_saves_nothing() -> void:
	start_game_with_full_storage()
	var state_before := GameState.save_data
	var screen := _screen_with_offer()

	card_buttons(screen)[0].pressed.emit()

	assert_same(GameState.save_data, state_before)
	assert_eq(GameState.save_data.boss_loot_claim_count, 0)
	assert_eq(repository.saved_documents.size(), 0)


func test_after_a_failed_claim_the_other_item_that_still_fits_can_be_chosen() -> void:
	# Nur eine Zelle ist frei: Der Helm (2 x 2) passt nicht, der Ring (1 x 1) schon.
	start_game_with_full_storage()
	var screen := _screen_with_offer()
	card_buttons(screen)[0].pressed.emit()

	card_buttons(screen)[1].pressed.emit()

	assert_eq(screen.get_offer().get_phase(), BossLootOffer.Phase.CLAIMED)
	assert_eq(GameState.save_data.storage_grid[-1].item_id, "warlock_ring")
	assert_eq(GameState.save_data.boss_loot_claim_count, 1)
	assert_eq(
		(choice_of(screen).get_node("%ClaimedLabel") as Label).text,
		"Warlock-Ring liegt jetzt im Lager."
	)


func test_a_failed_claim_does_not_log_an_error_because_a_full_storage_is_a_normal_case() -> void:
	start_game_with_full_storage()
	var screen := _screen_with_offer()

	card_buttons(screen)[0].pressed.emit()

	assert_eq(get_errors().size(), 0)


# Fehler, die es nicht geben darf


func test_an_item_that_is_not_part_of_the_loot_is_logged_with_its_code() -> void:
	# Ein Angebot mit einem Item, das nicht zur Beute des Warlock gehört (nach der Prüfung des
	# Inhalts unmöglich): Die Domain lehnt es ab, der Bildschirm zeigt die Meldung und loggt den Code.
	start_game_with(SaveData.create_new(game_content))
	var screen := build_screen()
	var offered: Array[String] = ["gear_head"]
	screen.show_victory(WARLOCK, BossLootOffer.create(offered))

	card_buttons(screen)[0].pressed.emit()

	assert_eq(screen.get_offer().get_phase(), BossLootOffer.Phase.FAILED)
	assert_eq(screen.get_offer().get_failure().code, ErrorCodes.BOSS_LOOT_ITEM_NOT_DROPPABLE)
	assert_push_error("BOSS_LOOT_ITEM_NOT_DROPPABLE")


func test_without_a_loaded_game_the_claim_fails_and_is_logged() -> void:
	# Die Arena gibt es nur in einem laufenden Spiel; trotzdem darf der Bildschirm nicht abstürzen.
	var screen := _screen_with_offer()

	card_buttons(screen)[0].pressed.emit()

	assert_eq(screen.get_offer().get_phase(), BossLootOffer.Phase.FAILED)
	assert_eq(screen.get_offer().get_failure().code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_push_error("GAME_STATE_NOT_LOADED")

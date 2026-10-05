extends BossResultScreenTestCase

# Portiert aus BossArenaScreen.tsx (TheIdle), Phase "result", ohne TS-Test: Nach dem Kampf zeigt
# ein Panel "Sieg!" mit "Warlock ist besiegt." (darunter die Beute-Auswahl) oder "Niederlage" mit
# "Versuch es erneut.", dazu den Knopf "Zurück". Hier kommt "Wiederholen" dazu (Auftrag zu 7d): ein
# neuer Kampf, ohne erst in die Hauptszene zu gehen. Der Bildschirm meldet beide Wünsche mit einem
# Signal (`retry_requested`, `back_requested`), die Arena und die Hauptszene führen sie aus
# (Regel 10: Call down, signal up). Die Auswahl der Beute und das Abholen:
# test_boss_result_screen_loot.gd.


func test_it_is_hidden_until_a_result_is_shown() -> void:
	var screen := build_screen()

	assert_false(screen.visible)


func test_a_victory_shows_the_title_and_the_text_of_the_reference() -> void:
	var screen := build_screen()

	screen.show_victory(WARLOCK, null)

	assert_true(screen.visible)
	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Sieg!")
	assert_eq(label_text(screen, "MessageLabel"), "Warlock ist besiegt.")


func test_a_defeat_shows_the_title_and_the_text_of_the_reference() -> void:
	var screen := build_screen()

	screen.show_defeat()

	assert_true(screen.visible)
	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Niederlage")
	assert_eq(label_text(screen, "MessageLabel"), "Versuch es erneut.")


func test_both_buttons_have_their_german_texts() -> void:
	var screen := build_screen()

	screen.show_defeat()

	assert_eq(button_of(screen, "RetryButton").text, "Wiederholen")
	assert_eq(button_of(screen, "BackButton").text, "Zurück")


func test_a_defeat_has_no_loot_choice() -> void:
	var screen := build_screen()

	screen.show_defeat()

	assert_false(choice_of(screen).visible)


func test_a_victory_with_an_offer_shows_the_choice_with_both_items() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := build_screen()

	screen.show_victory(WARLOCK, build_offer())

	assert_true(choice_of(screen).visible)
	assert_eq(card_buttons(screen).size(), 2)


func test_a_victory_without_an_offer_has_no_choice() -> void:
	# Eine Beutetabelle, aus der nichts fallen kann: Es gibt nichts zu wählen.
	var screen := build_screen()

	screen.show_victory(WARLOCK, null)

	assert_false(choice_of(screen).visible)
	assert_null(screen.get_offer())


func test_a_defeat_after_a_victory_hides_the_choice_again() -> void:
	# Der Bildschirm gehört einem Kampf; ein Test (und später ein zweiter Lauf) darf ihn
	# wiederverwenden.
	start_game_with(SaveData.create_new(game_content))
	var screen := build_screen()
	screen.show_victory(WARLOCK, build_offer())

	screen.show_defeat()

	assert_false(choice_of(screen).visible)
	assert_null(screen.get_offer())
	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Niederlage")


func test_the_retry_button_asks_for_a_new_fight() -> void:
	var screen := build_screen()
	screen.show_defeat()
	watch_signals(screen)

	button_of(screen, "RetryButton").pressed.emit()

	assert_signal_emit_count(screen, "retry_requested", 1)
	assert_signal_not_emitted(screen, "back_requested")


func test_the_back_button_asks_to_go_back_to_the_main_scene() -> void:
	var screen := build_screen()
	screen.show_defeat()
	watch_signals(screen)

	button_of(screen, "BackButton").pressed.emit()

	assert_signal_emit_count(screen, "back_requested", 1)
	assert_signal_not_emitted(screen, "retry_requested")

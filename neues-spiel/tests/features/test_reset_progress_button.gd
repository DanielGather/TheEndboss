extends UiStateTestCase

# Portiert aus ResetProgressButton.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür):
# Der Spielfortschritt lässt sich nicht rückgängig machen, deshalb zweistufig. Ein Klick auf
# "Fortschritt zurücksetzen" öffnet nur die Frage ("Wirklich zurücksetzen? …"), erst "Ja,
# endgültig zurücksetzen" setzt zurück, "Abbrechen" bricht ab. Neu gegenüber der Referenz
# (Beschluss 36): Es gibt kein Konto, der Text der Frage nennt weder Talente noch Login; das
# Zurücksetzen läuft über `GameState.reset_progress` (ein neuer Charakter mit den Starter-Items,
# gespeichert) und sichert die alte Datei nicht; der Zwischenzustand
# "resetting" der Referenz (wartet auf den Server) entfällt, das Zurücksetzen ist sofort fertig.
#
# Erwartete Werte: Ein neuer Charakter (`SaveData.create_new`) hat beide Skills auf Level 1 ohne XP,
# ein leeres Inventar, die Starter-Items iron_hat, copper_gloves und copper_boots im Lager, ein
# leeres aktives Raster und alle Zähler auf null (inventoryGrid.config.ts).

const ResetButtonScene = preload("res://src/features/profile/reset_progress_button.tscn")
const RestartButtonScene = preload("res://src/features/profile/restart_progress_button.tscn")


func _build_button() -> ResetProgressButton:
	return add_child_autofree(ResetButtonScene.instantiate()) as ResetProgressButton


func _press(button: ResetProgressButton, node_name: String) -> void:
	(button.get_node("%" + node_name) as Button).pressed.emit()


func _is_shown(button: ResetProgressButton, node_name: String) -> bool:
	return (button.get_node("%" + node_name) as Control).visible


func _started_with_progress() -> void:
	# Ein Spielstand mit Fortschritt: Level, Inventar, Ausrüstung, Zähler, Upgrades, Boss-Kämpfe.
	start_game_with(SaveFixture.rich_save())


# Zwei Stufen


func test_at_first_only_the_reset_button_is_shown() -> void:
	var button := _build_button()
	_started_with_progress()

	assert_true(_is_shown(button, "ResetButton"))
	assert_eq((button.get_node("%ResetButton") as Button).text, "Fortschritt zurücksetzen")
	assert_false(_is_shown(button, "ConfirmBox"))


func test_the_first_click_only_asks_and_changes_nothing() -> void:
	var button := _build_button()
	_started_with_progress()
	var state_before := GameState.save_data

	_press(button, "ResetButton")

	assert_true(_is_shown(button, "ConfirmBox"))
	assert_false(_is_shown(button, "ResetButton"))
	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")


func test_the_question_puts_the_focus_on_cancel() -> void:
	# PRD GUI-Untermenüs G2: Wer die Frage mit Enter oder Leertaste bestätigt, bricht ab, statt
	# aus Versehen zurückzusetzen.
	var button := _build_button()
	_started_with_progress()

	_press(button, "ResetButton")

	assert_true((button.get_node("%CancelButton") as Button).has_focus())


func test_cancel_gives_the_focus_back_to_the_reset_button() -> void:
	var button := _build_button()
	_started_with_progress()
	_press(button, "ResetButton")

	_press(button, "CancelButton")

	assert_true((button.get_node("%ResetButton") as Button).has_focus())


func test_the_question_names_what_is_lost_without_talents_or_login() -> void:
	var button := _build_button()
	_started_with_progress()

	_press(button, "ResetButton")

	var question := (button.get_node("%QuestionLabel") as Label).text
	assert_eq(
		question,
		(
			"Wirklich zurücksetzen? Alles geht unwiderruflich verloren, auch Level, Passivbaum,"
			+ " Talente und die Statistik."
		)
	)
	assert_eq((button.get_node("%ConfirmButton") as Button).text, "Ja, endgültig zurücksetzen")
	assert_eq((button.get_node("%CancelButton") as Button).text, "Abbrechen")


func test_cancelling_goes_back_and_changes_nothing() -> void:
	var button := _build_button()
	_started_with_progress()
	var state_before := GameState.save_data
	_press(button, "ResetButton")

	_press(button, "CancelButton")

	assert_true(_is_shown(button, "ResetButton"))
	assert_false(_is_shown(button, "ConfirmBox"))
	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")


func test_a_second_attempt_after_cancelling_asks_again() -> void:
	var button := _build_button()
	_started_with_progress()
	_press(button, "ResetButton")
	_press(button, "CancelButton")

	_press(button, "ResetButton")

	assert_true(_is_shown(button, "ConfirmBox"))


# Zurücksetzen


func test_confirming_resets_to_a_new_character() -> void:
	var button := _build_button()
	_started_with_progress()
	_press(button, "ResetButton")

	_press(button, "ConfirmButton")

	var save_data := GameState.save_data
	assert_eq(save_data.skills.smelting.level, 1)
	assert_eq(save_data.skills.smelting.xp, 0)
	assert_eq(save_data.skills.smithing.level, 1)
	assert_eq(save_data.skills.smithing.xp, 0)
	assert_eq(SaveFixture.material_quantities(save_data.holdings, GameState.game_content), {})
	assert_eq(save_data.active_grid.size(), 0)
	assert_eq(save_data.storage_grid.size(), 3, "die drei Starter-Items")
	assert_eq(save_data.account_stats.equipment_crafted_count, 0)
	assert_eq(save_data.account_stats.total_damage_dealt, 0.0)
	assert_eq(save_data.account_stats.dungeon_kill_count, 0)
	assert_eq(save_data.item_upgrades, {})
	assert_eq(save_data.boss_records.size(), 0)


func test_confirming_saves_the_new_character_once() -> void:
	var button := _build_button()
	_started_with_progress()
	_press(button, "ResetButton")

	_press(button, "ConfirmButton")

	assert_eq(repository.saved_documents.size(), 1)
	assert_eq(repository.saved_documents[0], GameState.save_data.to_dict())


func test_confirming_does_not_set_the_old_file_aside() -> void:
	# Beschluss 36: keine Sicherung der alten Datei (anders als "Neu anfangen" nach einem Ladefehler).
	var button := _build_button()
	_started_with_progress()
	_press(button, "ResetButton")

	_press(button, "ConfirmButton")

	assert_eq(repository.set_aside_times.size(), 0)


func test_after_the_reset_the_button_is_back_at_the_first_stage() -> void:
	var button := _build_button()
	_started_with_progress()
	_press(button, "ResetButton")

	_press(button, "ConfirmButton")

	assert_true(_is_shown(button, "ResetButton"))
	assert_false(_is_shown(button, "ConfirmBox"))


func test_the_reset_is_announced_to_the_interface() -> void:
	var button := _build_button()
	_started_with_progress()
	watch_signals(GameState)
	_press(button, "ResetButton")

	_press(button, "ConfirmButton")

	assert_signal_emitted(GameState, "skill_changed")
	assert_signal_emitted(GameState, "account_stats_changed")
	assert_signal_emitted(GameState, "stats_changed")


# Neustart mit Aufzeichnungen (Action.KEEP_RECORDS)


func test_the_restart_variant_keeps_account_stats_and_boss_records() -> void:
	var button := add_child_autofree(RestartButtonScene.instantiate()) as ResetProgressButton
	_started_with_progress()
	var stats_before := GameState.save_data.account_stats
	var records_before := GameState.save_data.boss_records.size()
	_press(button, "ResetButton")

	_press(button, "ConfirmButton")

	var save_data := GameState.save_data
	assert_same(save_data.account_stats, stats_before)
	assert_eq(save_data.boss_records.size(), records_before)
	assert_eq(SaveFixture.material_quantities(save_data.holdings, GameState.game_content), {})
	assert_eq(save_data.skills.smelting.level, 1)
	assert_eq(save_data.storage_grid.size(), 3, "die drei Starter-Items")
	assert_eq(repository.saved_documents.size(), 1)


# Ohne Spiel


func test_before_the_game_is_loaded_the_button_is_hidden() -> void:
	var button := _build_button()

	assert_false(button.visible)


func test_the_button_appears_when_the_game_is_loaded() -> void:
	var button := _build_button()

	_started_with_progress()

	assert_true(button.visible)


func test_a_confirmed_reset_without_a_game_shows_the_reason_and_goes_back() -> void:
	# Der Knopf ist dann unsichtbar; das Signal umgeht ihn (z. B. ein veralteter Klick).
	var button := _build_button()
	_press(button, "ResetButton")

	_press(button, "ConfirmButton")

	var message := button.get_node("%MessageLabel") as Label
	assert_true(message.visible)
	assert_eq(message.text, "Es ist kein Spielstand geladen.")
	assert_eq(message.theme_type_variation, &"DangerLabel")
	assert_false(_is_shown(button, "ConfirmBox"))


func test_the_message_goes_away_with_the_next_question() -> void:
	var button := _build_button()
	_press(button, "ResetButton")
	_press(button, "ConfirmButton")

	_press(button, "ResetButton")

	assert_false((button.get_node("%MessageLabel") as Label).visible)

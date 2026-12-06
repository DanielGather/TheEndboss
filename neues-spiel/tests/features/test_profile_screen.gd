extends UiStateTestCase

# Portiert aus ProfileScreen.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): das
# Profil ist eine Spalte aus dem Profil-Fenster mit "Fortschritt zurücksetzen" und darunter den
# Account-Stats. Ohne Konto (Beschluss 36) entfallen Charaktername, E-Mail, "Abmelden" und der
# Passwort-Reset; übrig bleibt der zweistufige Reset-Knopf.

const ProfileScreenScene = preload("res://src/features/profile/profile_screen.tscn")

## Alle Beschriftungen, die das Profil haben darf: die Reset-Knöpfe mit ihren zwei Stufen (seit
## 15.11.2026 ohne Reiter; Meilensteine entfallen, der Passivbaum hat seinen eigenen Eintrag).
const ALLOWED_BUTTON_TEXTS: Array[String] = [
	"Fortschritt zurücksetzen",
	"Ja, endgültig zurücksetzen",
	"Abbrechen",
	"Neustart (Statistiken behalten)",
	"Ja, neu starten",
]


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _build_screen() -> Control:
	return add_child_autofree(ProfileScreenScene.instantiate()) as Control


func test_the_account_stats_come_first_and_the_reset_section_below() -> void:
	# PRD UI-Überarbeitung 5.4: Die Zurücksetzen-Knöpfe stehen in einem eigenen Abschnitt.
	var screen := _build_screen()

	var danger_panel := screen.get_node("%DangerPanel")
	var stats_panel := screen.get_node("%AccountStatsPanel")
	assert_true(danger_panel is TitledPanel)
	assert_eq((danger_panel as TitledPanel).title, "Zurücksetzen")
	assert_true(stats_panel is AccountStatsPanel)
	assert_lt(stats_panel.get_index(), danger_panel.get_index())


func test_the_reset_section_holds_the_reset_button() -> void:
	var screen := _build_screen()

	var reset_button := screen.get_node("%ResetProgressButton")
	assert_true(reset_button is ResetProgressButton)
	assert_true(screen.get_node("%DangerPanel").is_ancestor_of(reset_button))


func test_the_reset_section_holds_the_restart_button_that_keeps_records() -> void:
	var screen := _build_screen()

	var restart_buttons := screen.find_children("RestartProgressButton", "", true, false)
	assert_eq(restart_buttons.size(), 1)
	assert_eq(
		(restart_buttons[0] as ResetProgressButton).action, ResetProgressButton.Action.KEEP_RECORDS
	)
	assert_true(screen.get_node("%DangerPanel").is_ancestor_of(restart_buttons[0]))


func test_there_is_no_sign_out_no_password_reset_and_no_account_data() -> void:
	var screen := _build_screen()

	for found_button in screen.find_children("*", "Button", true, false):
		if found_button is EncyclopediaButton:
			continue  # Kopfzeile (PRD GUI-Untermenüs G11)
		var button_text := (found_button as Button).text
		if button_text.begins_with("Dev: "):
			continue  # Dev-Knöpfe der Meilensteine, nur im Debug-Build
		assert_has(ALLOWED_BUTTON_TEXTS, button_text)


func test_the_screen_follows_the_game() -> void:
	var screen := _build_screen()

	start_game_with(SaveFixture.rich_save())

	var first_tile := screen.find_children("*", "AccountStatTile", true, false)[0]
	# Die erste Kachel ist die Gesamtspielzeit (3 600 000 ms im Fixture-Stand).
	assert_eq((first_tile.get_node("%ValueLabel") as Label).text, "60:00")
	assert_true((screen.get_node("%ResetProgressButton") as Control).visible)


# PRD GUI-Untermenüs P10


func test_the_head_has_the_title_and_the_encyclopedia_button_on_the_right() -> void:
	# G11: Titel oben links, Enzyklopädie-Knopf in der Kopfzeile rechts (wie auf der Charakter-Seite).
	var screen := _build_screen()

	var head := screen.get_node("%Head") as HBoxContainer
	assert_eq(head.get_index(), 0)
	var title := head.get_child(0) as Label
	assert_eq(title.text, "Profil")
	var button := head.get_child(head.get_child_count() - 1)
	assert_true(button is EncyclopediaButton)
	assert_eq((button as EncyclopediaButton).page, InfoSection.Category.FIRST_STEPS)


func test_each_reset_has_its_own_block_with_an_explanation_before_the_button() -> void:
	# 4.11: Der Unterschied der beiden Resets ist ohne Klick lesbar; die Rückfrage eines Knopfs steht
	# in seinem eigenen Block, nicht unter dem anderen Knopf.
	var screen := _build_screen()
	start_game_with(SaveFixture.rich_save())

	var expected: Dictionary[String, Array] = {
		"ResetBlock": ["ResetProgressButton", "Löscht alles, auch Level"],
		"RestartBlock": ["RestartProgressButton", "Die Konto-Statistik bleibt"],
	}
	for block_name: String in expected:
		var block := screen.get_node("%" + block_name) as VBoxContainer
		assert_true(screen.get_node("%DangerPanel").is_ancestor_of(block))
		var explanation := block.get_child(0) as Label
		assert_true(explanation.visible)
		assert_string_contains(explanation.text, expected[block_name][1])
		assert_eq(explanation.autowrap_mode, TextServer.AUTOWRAP_WORD_SMART)
		assert_eq(block.get_child(1).name, expected[block_name][0])


func test_the_reset_block_comes_before_the_restart_block() -> void:
	var screen := _build_screen()

	assert_lt(
		screen.get_node("%ResetBlock").get_index(), screen.get_node("%RestartBlock").get_index()
	)


func test_opening_and_cancelling_both_resets_changes_nothing() -> void:
	# Prüfschritt P10: Profil → beide Resets öffnen und abbrechen.
	var screen := _build_screen()
	start_game_with(SaveFixture.rich_save())
	var save_before := GameState.save_data

	for button_name: String in ["ResetProgressButton", "RestartProgressButton"]:
		var reset := screen.find_child(button_name, true, false) as ResetProgressButton
		(reset.get_node("%ResetButton") as Button).pressed.emit()
		var cancel := reset.get_node("%CancelButton") as Button
		assert_true(cancel.has_focus(), button_name)
		cancel.pressed.emit()
		assert_true((reset.get_node("%ResetButton") as Button).has_focus(), button_name)

	assert_same(GameState.save_data, save_before)

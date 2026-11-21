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
	assert_eq((danger_panel as TitledPanel).title, "Fortschritt zurücksetzen")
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
		var button_text := (found_button as Button).text
		if button_text.begins_with("Dev: "):
			continue  # Dev-Knöpfe der Meilensteine, nur im Debug-Build
		assert_has(ALLOWED_BUTTON_TEXTS, button_text)


func test_the_screen_follows_the_game() -> void:
	var screen := _build_screen()

	start_game_with(SaveFixture.rich_save())

	var first_tile := screen.get_node("%AccountStatsPanel").get_node("%Tiles").get_child(0)
	assert_eq((first_tile.get_node("%ValueLabel") as Label).text, "6")
	assert_true((screen.get_node("%ResetProgressButton") as Control).visible)

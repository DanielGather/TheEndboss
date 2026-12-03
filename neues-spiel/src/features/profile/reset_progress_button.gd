class_name ResetProgressButton
extends VBoxContainer
## Spielfortschritt zurücksetzen (ResetProgressButton.tsx in TheIdle): nicht rückgängig zu machen,
## daher zweistufig. Der erste Klick öffnet nur die Frage ("Wirklich zurücksetzen? …"), erst "Ja,
## endgültig zurücksetzen" ruft `GameState.reset_progress` auf (ein neuer Charakter mit den
## Starter-Items, gespeichert), "Abbrechen" geht zurück. Beschluss 36: ohne Sicherung der alten
## Datei und ohne Konto (die Frage nennt weder Talente noch Login). Den Zwischenzustand "resetting"
## der Referenz (wartet auf den Server) gibt es nicht, das Zurücksetzen ist sofort fertig.
##
## Die Frage legt den Fokus auf "Abbrechen", damit Enter oder Leertaste nicht aus Versehen
## zurücksetzen; "Abbrechen" gibt ihn dem Knopf zurück (PRD GUI-Untermenüs G2).
##
## Das Panel liest nur den `GameState` (Beschluss 35): Es ist nur zu sehen, solange ein Spiel läuft.
## Die Stufe ist Zustand der Oberfläche.

enum Step {
	IDLE,
	CONFIRMING,
}

## Was zurückgesetzt wird.
enum Action {
	## Alles (`GameState.reset_progress`).
	RESET_ALL,
	## Ein Neustart, der nur die Statistik behält (`restart_keeping_records`).
	KEEP_RECORDS,
	## Nur das Charakter-Level samt Passivbaum (`reset_character_level`; Wunsch von Daniel vom
	## 15.11.2026, Knopf im Charakter-Fenster).
	CHARACTER_LEVEL,
}

## Welche der Aktionen der Knopf ausführt.
@export var action: Action = Action.RESET_ALL

var _step: Step = Step.IDLE

@onready var _reset_button: Button = %ResetButton
@onready var _confirm_box: VBoxContainer = %ConfirmBox
@onready var _confirm_button: Button = %ConfirmButton
@onready var _cancel_button: Button = %CancelButton
@onready var _message_label: Label = %MessageLabel


func _ready() -> void:
	_reset_button.pressed.connect(_on_reset_button_pressed)
	_confirm_button.pressed.connect(_on_confirm_button_pressed)
	_cancel_button.pressed.connect(_on_cancel_button_pressed)
	GameState.load_state_changed.connect(_on_load_state_changed)
	refresh()


## Zeigt die aktuelle Stufe; ohne Spiel ist der ganze Baustein unsichtbar.
func refresh() -> void:
	visible = GameState.has_game()
	_reset_button.visible = _step == Step.IDLE
	_confirm_box.visible = _step == Step.CONFIRMING


func _go_to(new_step: Step) -> void:
	_step = new_step
	refresh()


func _on_reset_button_pressed() -> void:
	_message_label.visible = false
	_go_to(Step.CONFIRMING)
	_cancel_button.grab_focus()


func _on_cancel_button_pressed() -> void:
	_go_to(Step.IDLE)
	_reset_button.grab_focus()


func _on_confirm_button_pressed() -> void:
	var outcome := _run_action()
	if not outcome.is_ok:
		_message_label.text = outcome.message
		_message_label.visible = true
	_go_to(Step.IDLE)


func _run_action() -> Outcome:
	match action:
		Action.KEEP_RECORDS:
			return GameState.restart_keeping_records()
		Action.CHARACTER_LEVEL:
			return GameState.reset_character_level()
	return GameState.reset_progress()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()

class_name ResetProgressButton
extends VBoxContainer
## Spielfortschritt zurücksetzen (ResetProgressButton.tsx in TheIdle): nicht rückgängig zu machen,
## daher zweistufig. Der erste Klick öffnet nur die Frage ("Wirklich zurücksetzen? …"), erst "Ja,
## endgültig zurücksetzen" ruft `GameState.reset_progress` auf (ein neuer Charakter mit den
## Starter-Items, gespeichert), "Abbrechen" geht zurück. Beschluss 36: ohne Sicherung der alten
## Datei und ohne Konto (die Frage nennt weder Talente noch Login). Den Zwischenzustand "resetting"
## der Referenz (wartet auf den Server) gibt es nicht, das Zurücksetzen ist sofort fertig.
##
## Das Panel liest nur den `GameState` (Beschluss 35): Es ist nur zu sehen, solange ein Spiel läuft.
## Die Stufe ist Zustand der Oberfläche.

enum Step {
	IDLE,
	CONFIRMING,
}

## Statt alles zurückzusetzen, einen Neustart machen, der Account-Stats und Boss-Rekorde behält
## (`GameState.restart_keeping_records`).
@export var keeps_records: bool = false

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


func _on_cancel_button_pressed() -> void:
	_go_to(Step.IDLE)


func _on_confirm_button_pressed() -> void:
	var outcome := (
		GameState.restart_keeping_records() if keeps_records else GameState.reset_progress()
	)
	if not outcome.is_ok:
		_message_label.text = outcome.message
		_message_label.visible = true
	_go_to(Step.IDLE)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()

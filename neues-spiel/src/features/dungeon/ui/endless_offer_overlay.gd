class_name EndlessOfferOverlay
extends Control
## Die Frage am Ende einer geschafften Stufe: "Endlos weiterspielen" oder "Beenden". Ein Rahmen über
## dem abgedunkelten Lauf, nach dem Muster des Pausenmenüs: Es läuft nur, solange der Baum pausiert
## (`PROCESS_MODE_WHEN_PAUSED`), und führt nichts selbst aus. Es meldet den Wunsch, der Lauf
## entscheidet (Call down, signal up). Esc tut hier nichts: Die Frage soll bewusst beantwortet
## werden.

## Der Spieler spielt weiter.
signal continue_requested
## Der Spieler beendet den Lauf.
signal finish_requested

## Überschrift, Text und Knöpfe.
@export var ui_config: DungeonUiConfig

@onready var _panel: TitledPanel = %Panel
@onready var _text_label: Label = %TextLabel
@onready var _continue_button: Button = %ContinueButton
@onready var _finish_button: Button = %FinishButton


func _ready() -> void:
	_panel.title = ui_config.endless_offer_title
	_text_label.text = ui_config.endless_offer_text
	_continue_button.text = ui_config.endless_continue_button
	_finish_button.text = ui_config.endless_finish_button
	_continue_button.pressed.connect(continue_requested.emit)
	_finish_button.pressed.connect(finish_requested.emit)


## Zeigt die Frage; der Fokus liegt auf "Endlos weiterspielen".
func open() -> void:
	visible = true
	_continue_button.grab_focus()


func close() -> void:
	visible = false

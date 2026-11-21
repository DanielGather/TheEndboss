class_name LoadFailureDialog
extends Control
## Der Dialog, wenn sich der Spielstand nicht laden lässt (Beschlüsse 29 und 34). Er erklärt in
## einem deutschen Satz, was passiert ist und was jeder Knopf tut, und nennt darunter klein den
## Fehlercode und den Dateipfad. Zwei Wege:
##   - "Neu anfangen": Die beschädigte Datei wird als `savegame.corrupt-<Zeit>.json` gesichert (nie
##     gelöscht), und ein neuer Charakter beginnt
## (`GameState.start_new_character_after_load_failure`).
##     Scheitert das Sichern, bleibt der Dialog offen und nennt den Grund.
##   - "Beenden": nichts wird angefasst. Der Dialog meldet es der Hauptszene (`quit_chosen`), die
## das     Spiel schließt (`get_tree().quit()`).
##
## Der Dialog liest nur den `GameState` (Beschluss 35) und ist nur im Zustand `LOAD_FAILED` zu
## sehen; bis dahin läuft kein Spiel, und der `SaveService` schreibt nichts. Er zoomt beim
## Erscheinen weich auf wie `UiModal` (PRD UI-Überarbeitung 5.6).

## Der Spieler will das Spiel beenden.
signal quit_chosen

@onready var _dimmer: Control = %Dimmer
@onready var _dialog: Control = %Dialog
@onready var _details_label: Label = %DetailsLabel
@onready var _error_label: Label = %ErrorLabel
@onready var _start_over_button: Button = %StartOverButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_start_over_button.pressed.connect(_on_start_over_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	GameState.load_state_changed.connect(_on_load_state_changed)
	refresh()


## Liest den `GameState` und zeigt den Dialog, solange der Spielstand nicht geladen werden konnte.
func refresh() -> void:
	var was_visible := visible
	visible = GameState.load_state == GameState.LoadState.LOAD_FAILED
	if not visible:
		_error_label.visible = false
		return
	if not was_visible:
		UiMotion.pop_in(_dialog, _dimmer)

	var failure := GameState.load_failure
	_details_label.text = (
		"Fehlercode: %s\nDatei: %s\nEinzelheiten: %s"
		% [failure.code, GameState.get_save_location(), failure.message]
	)


func _on_start_over_pressed() -> void:
	var outcome := GameState.start_new_character_after_load_failure()
	if outcome.is_ok:
		return
	_error_label.text = "Neu anfangen ist gescheitert: %s" % outcome.message
	_error_label.visible = true


func _on_quit_pressed() -> void:
	quit_chosen.emit()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()

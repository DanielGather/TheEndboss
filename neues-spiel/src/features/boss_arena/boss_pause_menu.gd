class_name BossPauseMenu
extends Control
## Das Pausenmenü im Boss-Kampf (in der Referenz: der Knopf "Aufgeben", `forfeit()` in BossGame.ts):
## ein Rahmen über dem abgedunkelten Kampf mit den Knöpfen "Weiterspielen" und "Aufgeben". Esc
## schließt es wieder, wie "Weiterspielen".
##
## Es läuft nur, solange der Baum pausiert (`PROCESS_MODE_WHEN_PAUSED`, Regel 10), und führt nichts
## selbst aus: Es meldet den Wunsch, die Arena pausiert, setzt fort oder gibt auf (Call down, signal
## up).

## Der Spieler will weiterspielen (Knopf oder Esc).
signal resume_requested
## Der Spieler gibt den Kampf auf.
signal forfeit_requested

## Überschrift und Knöpfe.
@export var ui_config: BossEncounterUiConfig

@onready var _panel: TitledPanel = %Panel
@onready var _resume_button: Button = %ResumeButton
@onready var _forfeit_button: Button = %ForfeitButton


func _ready() -> void:
	_panel.title = ui_config.pause_title
	_resume_button.text = ui_config.resume_button
	_forfeit_button.text = ui_config.forfeit_button
	_resume_button.pressed.connect(resume_requested.emit)
	_forfeit_button.pressed.connect(forfeit_requested.emit)


## Esc setzt fort, solange das Menü offen ist.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	resume_requested.emit()


## Zeigt das Menü; der Fokus liegt auf "Weiterspielen", damit Enter es auslöst.
func open() -> void:
	visible = true
	_resume_button.grab_focus()


func close() -> void:
	visible = false

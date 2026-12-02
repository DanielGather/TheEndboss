class_name ProfileScreen
extends VBoxContainer
## Die Profil-Seite (PRD GUI-Untermenüs P10): Kopfzeile mit Titel und Enzyklopädie-Knopf rechts,
## darunter die Konto-Statistik und am Ende der Abschnitt „Zurücksetzen“. Jeder der beiden Resets
## steht in einem eigenen Block mit einer Zeile, was verloren geht und was bleibt, damit der
## Unterschied ohne Klick lesbar ist. Die Seite setzt nur die Texte; Logik und Rückfrage liegen in
## den Knöpfen (`ResetProgressButton`).

## Die Texte der Seite.
@export var ui_config: ProfileUiConfig

@onready var _title_label: Label = %TitleLabel
@onready var _danger_panel: TitledPanel = %DangerPanel
@onready var _danger_hint: Label = %DangerHint
@onready var _reset_explanation: Label = %ResetExplanation
@onready var _restart_explanation: Label = %RestartExplanation


func _ready() -> void:
	_title_label.text = ui_config.page_title
	_danger_panel.title = ui_config.reset_section_title
	_danger_hint.text = ui_config.reset_section_hint
	_reset_explanation.text = ui_config.reset_explanation
	_restart_explanation.text = ui_config.restart_explanation

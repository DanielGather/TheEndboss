class_name MasteryResultRow
extends VBoxContainer
## Die Zeilen des Talentbaums auf einem Ergebnis-Bildschirm (PRD Feuerball-Talentbaum 8.1): die
## Kills der Fähigkeit in diesem Lauf und insgesamt, ein neu freier Rang hervorgehoben mit dem Knopf
## "Zu den Talenten". Ein Baustein: Er zeigt einen `MasteryRunReport` und meldet den Knopf als
## Wunsch (Regel 10). Ohne Bericht (keine Fähigkeit mit Baum) ist er unsichtbar.

## Der Spieler will zum Talente-Screen.
signal talents_requested

## Texte der Zeilen und des Knopfs.
@export var ui_config: MasteryUiConfig

@onready var _kills_label: Label = %KillsLabel
@onready var _rank_label: Label = %RankLabel
@onready var _talents_button: Button = %TalentsButton


func _ready() -> void:
	_talents_button.text = ui_config.to_talents_button_text
	_talents_button.pressed.connect(talents_requested.emit)
	visible = false


## Zeigt den Bericht; `null` blendet die Zeilen aus.
func show_report(report: MasteryRunReport) -> void:
	visible = report != null
	if report == null:
		return
	_kills_label.text = (
		ui_config
		. result_kills_format
		. format(
			{
				"name": report.ability_name,
				"gained": GermanNumberFormat.format_whole_number(report.kills_gained),
				"total": GermanNumberFormat.format_whole_number(report.total_kills),
			}
		)
	)
	_rank_label.visible = report.has_new_rank()
	_talents_button.visible = report.has_new_rank()
	_rank_label.text = ui_config.new_rank_format.format({"rank": report.new_rank})

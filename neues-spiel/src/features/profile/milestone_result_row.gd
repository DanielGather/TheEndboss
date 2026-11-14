class_name MilestoneResultRow
extends VBoxContainer
## Der Hinweis der Meilensteine auf einem Ergebnis-Bildschirm (PRD Account-Meilensteine 6.2): Wurde
## im Lauf oder Kampf ein Meilenstein erreicht, steht er mit den freien Punkten da, mehrere werden
## zusammengefasst, dazu der Knopf „Zu den Meilensteinen“. Ohne neuen Meilenstein unsichtbar. Ein
## Baustein: Er zeigt einen `MilestoneRunReport` und meldet den Knopf als Wunsch.

## Der Spieler will zum Profil-Reiter „Meilensteine“.
signal milestones_requested

## Texte der Zeile und des Knopfs.
@export var ui_config: MilestonesUiConfig

@onready var _message_label: Label = %MilestoneMessageLabel
@onready var _milestones_button: Button = %MilestonesButton


func _ready() -> void:
	_milestones_button.text = ui_config.to_milestones_button_text
	_milestones_button.pressed.connect(milestones_requested.emit)
	visible = false


## Zeigt den Bericht; `null` oder ein Lauf ohne neuen Meilenstein blendet den Hinweis aus.
func show_report(report: MilestoneRunReport) -> void:
	visible = report != null and report.has_new_milestone()
	if not visible:
		return
	if report.milestones_reached == 1:
		_message_label.text = (
			ui_config
			. result_single_format
			. format(
				{
					"kills": GermanNumberFormat.format_whole_number(report.highest_reached_kills),
					"points": report.available_points,
				}
			)
		)
	else:
		_message_label.text = ui_config.result_multi_format.format(
			{"count": report.milestones_reached, "points": report.available_points}
		)

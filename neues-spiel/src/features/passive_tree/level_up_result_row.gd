class_name LevelUpResultRow
extends VBoxContainer
## Der Hinweis auf einem Ergebnis-Bildschirm, dass der Charakter aufgestiegen ist (seit 15.11.2026,
## ersetzt den Hinweis der Meilensteine): neues Level und freie Punkte, dazu der Knopf "Zum
## Passivbaum". Ohne Level-up unsichtbar. Ein Baustein: Er zeigt einen `LevelUpReport` und meldet
## den Knopf als Wunsch.

## Der Spieler will zum Passivbaum.
signal passive_tree_requested

## Texte der Zeile und des Knopfs.
@export var ui_config: PassiveTreeUiConfig

@onready var _message_label: Label = %LevelUpMessageLabel
@onready var _passive_tree_button: Button = %PassiveTreeButton


func _ready() -> void:
	_passive_tree_button.text = ui_config.to_passive_tree_button_text
	_passive_tree_button.pressed.connect(passive_tree_requested.emit)
	visible = false


## Zeigt den Bericht; `null` oder ein Lauf ohne Level-up blendet den Hinweis aus.
func show_report(report: LevelUpReport) -> void:
	visible = report != null and report.has_level_up()
	if not visible:
		return
	_message_label.text = (
		ui_config
		. level_up_result_format
		. format(
			{
				"level": report.level_after,
				"gained": report.get_levels_gained(),
				"points": report.available_points,
			}
		)
	)

class_name MasteryResultRow
extends VBoxContainer
## Die Zeilen des Talentbaums auf einem Ergebnis-Bildschirm (PRD Feuerball-Talentbaum 8.1): die
## Kills der Fähigkeit in diesem Lauf und insgesamt, ein neu freier Rang hervorgehoben mit dem Knopf
## "Zu den Talenten". Ein Baustein: Er zeigt einen `MasteryRunReport` und meldet den Knopf als
## Wunsch (Regel 10). Darunter je weiterem Zauber mit Kills im Lauf (gebundener Zauber) seine Kills
## und ein neuer Rang mit Namen (PRD Talentbäume der Zauber 8). Ohne Bericht (keine Fähigkeit mit
## Baum) ist er unsichtbar.

## Der Spieler will zum Talente-Screen.
signal talents_requested

## Texte der Zeilen und des Knopfs.
@export var ui_config: MasteryUiConfig

## Die Zeilen der weiteren Zauber (vor dem Knopf).
var _other_labels: Array[Label] = []

@onready var _kills_label: Label = %KillsLabel
@onready var _rank_label: Label = %RankLabel
@onready var _talents_button: Button = %TalentsButton


func _ready() -> void:
	_talents_button.text = ui_config.to_talents_button_text
	_talents_button.pressed.connect(talents_requested.emit)
	visible = false


## Zeigt den Bericht des Start-Zaubers (`null`: ohne seine Zeilen) und die weiterer Zauber
## (`others`); ohne beides unsichtbar.
func show_report(report: MasteryRunReport, others: Array[MasteryRunReport] = []) -> void:
	visible = report != null or not others.is_empty()
	_show_others(others)
	var any_new_rank := others.any(
		func(other: MasteryRunReport) -> bool: return other.has_new_rank()
	)
	_kills_label.visible = report != null
	_rank_label.visible = report != null and report.has_new_rank()
	_talents_button.visible = _rank_label.visible or any_new_rank
	if report == null:
		return
	_kills_label.text = _format_kills(report)
	_rank_label.text = ui_config.new_rank_format.format({"rank": report.new_rank})


## Die Texte der Zeilen weiterer Zauber, von oben nach unten (für Tests).
func get_other_texts() -> Array[String]:
	var texts: Array[String] = []
	for label in _other_labels:
		texts.append(label.text)
	return texts


func _show_others(others: Array[MasteryRunReport]) -> void:
	for label in _other_labels:
		remove_child(label)
		label.queue_free()
	_other_labels.clear()
	for other in others:
		_add_other_line(_format_kills(other), &"")
		if other.has_new_rank():
			_add_other_line(
				ui_config.other_new_rank_format.format(
					{"name": other.ability_name, "rank": other.new_rank}
				),
				&"AccentLabel"
			)


func _add_other_line(text: String, variation: StringName) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	add_child(label)
	move_child(label, _talents_button.get_index())
	_other_labels.append(label)


func _format_kills(report: MasteryRunReport) -> String:
	return (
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

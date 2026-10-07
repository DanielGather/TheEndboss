class_name BossSelectRow
extends HBoxContainer
## Eine Zeile der Boss-Auswahl: der Name des Boss, seine bisherigen Kämpfe und der Knopf "Kampf
## beginnen". Ein Baustein: Er kennt weder den `GameState` noch die Arena, er zeigt, was ihm
## `show_boss` sagt, und meldet den Wunsch per Signal.

## Der Spieler will den Kampf gegen diesen Boss beginnen.
signal fight_requested

@onready var _name_label: Label = %NameLabel
@onready var _record_label: Label = %RecordLabel
@onready var _fight_button: Button = %FightButton


func _ready() -> void:
	_fight_button.pressed.connect(fight_requested.emit)


## Zeigt diesen Boss: Name, Text der bisherigen Kämpfe und die Beschriftung des Knopfes.
func show_boss(boss_name: String, record_text: String, fight_text: String) -> void:
	_name_label.text = boss_name
	_record_label.text = record_text
	_fight_button.text = fight_text

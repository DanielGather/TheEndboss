class_name AccountStatTile
extends PanelContainer
## Eine Kachel der Account-Stats (`account-stats-grid__tile` in AccountStatsPanel.tsx in
## TheIdle): oben die Zahl, darunter die Beschriftung. Der Baustein zeigt nur, was er bekommt.

@onready var _value_label: Label = %ValueLabel
@onready var _name_label: Label = %NameLabel


func show_tile(value_text: String, name_text: String) -> void:
	_value_label.text = value_text
	_name_label.text = name_text

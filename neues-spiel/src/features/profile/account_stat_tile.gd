class_name AccountStatTile
extends PanelContainer
## Eine Kachel der Account-Stats (`account-stats-grid__tile` in AccountStatsPanel.tsx in
## TheIdle): oben die Zahl, darunter die Beschriftung. Die Zahl zählt beim Öffnen der Seite hoch
## (`CountUpLabel`, PRD UI-Überarbeitung 5.4). Der Baustein zeigt nur, was er bekommt.

@onready var _value_label: CountUpLabel = %ValueLabel
@onready var _name_label: Label = %NameLabel


## Zeigt diese Zahl (`formatter` macht daraus den Text) mit dieser Beschriftung.
func show_count(value: float, formatter: Callable, name_text: String) -> void:
	_value_label.show_value(value, formatter)
	_name_label.text = name_text


## Zählt die Zahl von 0 bis zu ihrem Wert (beim Öffnen der Seite).
func replay_count() -> void:
	_value_label.replay_from_zero()

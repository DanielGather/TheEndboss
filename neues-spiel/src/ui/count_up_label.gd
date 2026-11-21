class_name CountUpLabel
extends Label
## Eine Zahl, die bei einer Änderung hochzählt (PRD UI-Überarbeitung 4, Etappe 8; neu, ohne Vorbild
## in TheIdle): `show_value` zählt vom zuletzt gezeigten Wert zum neuen (`UiMotion.count_up`). Das
## erste Zeigen und ein unsichtbares Label springen sofort, damit nichts beim Aufbau zählt.
## `replay_from_zero` zählt beim Öffnen einer Seite von 0 bis zum Wert.

## Der zuletzt gezeigte Wert (NAN = noch keiner).
var _value: float = NAN
var _formatter: Callable = Callable()


## Zeigt diesen Wert; `formatter` macht aus einer Zahl den Text.
func show_value(value: float, formatter: Callable) -> void:
	var previous := _value
	_value = value
	_formatter = formatter
	if is_nan(previous) or not is_visible_in_tree():
		UiMotion.count_up(self, value, value, formatter)
		return
	UiMotion.count_up(self, previous, value, formatter)


## Zählt von 0 bis zum gezeigten Wert (beim Öffnen einer Seite). Ohne Wert passiert nichts.
func replay_from_zero() -> void:
	if is_nan(_value):
		return
	UiMotion.count_up(self, 0.0, _value, _formatter)


## Der Wert, auf den die Zahl zählt.
func get_value() -> float:
	return _value

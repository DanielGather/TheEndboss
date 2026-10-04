class_name FakeDisplayAdapter
extends DisplayAdapter
## Test-Fälschung des `DisplayAdapter`: schaltet nichts um, zählt nur die Aufrufe. Für die Tests der
## Hauptszene (die Eingabe F11 oder Alt+Enter soll das Umschalten auslösen).

## Wie oft `toggle_fullscreen` aufgerufen wurde.
var toggle_count: int = 0


func toggle_fullscreen() -> void:
	toggle_count += 1

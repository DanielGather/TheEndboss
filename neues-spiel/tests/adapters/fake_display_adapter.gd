class_name FakeDisplayAdapter
extends DisplayAdapter
## Test-Fälschung des `DisplayAdapter`: schaltet nichts um, zählt nur die Aufrufe. Für die Tests der
## Hauptszene (die Eingabe F11 oder Alt+Enter soll das Umschalten auslösen, die UI-Größe soll ihren
## Maßstab bekommen, ohne den Maßstab des Testlaufs zu ändern).

## Wie oft `toggle_fullscreen` aufgerufen wurde.
var toggle_count: int = 0
## Die Maßstäbe, die `apply_content_scale` bekam, in der Reihenfolge.
var applied_content_scales: Array[float] = []
## Das Fenster des letzten `apply_content_scale`.
var last_window: Window = null


func toggle_fullscreen() -> void:
	toggle_count += 1


func apply_content_scale(window: Window, factor: float) -> void:
	last_window = window
	applied_content_scales.append(factor)

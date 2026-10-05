class_name FakeCursorAdapter
extends CursorAdapter
## Test-Fälschung des `CursorAdapter`: verändert den Mauszeiger nicht, zählt nur die Aufrufe. Für
## die Tests des Zielcursors und der Arena (sie soll den Zeiger verstecken, solange sie offen ist,
## und beim Schließen wieder zeigen).

## Wie oft `hide_system_cursor` aufgerufen wurde.
var hide_count: int = 0
## Wie oft `show_system_cursor` aufgerufen wurde.
var show_count: int = 0


func hide_system_cursor() -> void:
	hide_count += 1


func show_system_cursor() -> void:
	show_count += 1

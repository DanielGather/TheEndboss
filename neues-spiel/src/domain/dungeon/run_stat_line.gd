class_name RunStatLine
extends RefCounted
## Eine Zeile des Charakterfensters im Dungeon: entweder eine Gruppenüberschrift oder ein Wert mit
## Namen. Pflichtfelder je Art kommen über `heading` und `value` (Regel 4).

## Der Name des Werts oder der Text der Überschrift.
var label: String
## Der Wert als Text; bei einer Überschrift leer.
var value_text: String
## Ist es eine Gruppenüberschrift?
var is_heading: bool


static func heading(text: String) -> RunStatLine:
	var line := RunStatLine.new()
	line.label = text
	line.value_text = ""
	line.is_heading = true
	return line


static func value(name: String, text: String) -> RunStatLine:
	var line := RunStatLine.new()
	line.label = name
	line.value_text = text
	line.is_heading = false
	return line

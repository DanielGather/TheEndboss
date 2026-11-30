class_name PassiveTooltipLine
extends RefCounted
## Eine Zeile im Infokasten des Passivbaums: ihr Text und, wenn sie hervorgehoben ist (Gewinn grün,
## Verlust rot), ihre Farbe.

var text: String
## Hat die Zeile eine eigene Farbe? Sonst gilt die des Themes.
var has_color: bool = false
var color: Color = Color.WHITE


static func create(line_text: String) -> PassiveTooltipLine:
	var line := PassiveTooltipLine.new()
	line.text = line_text
	return line


static func create_colored(line_text: String, line_color: Color) -> PassiveTooltipLine:
	var line := create(line_text)
	line.has_color = true
	line.color = line_color
	return line

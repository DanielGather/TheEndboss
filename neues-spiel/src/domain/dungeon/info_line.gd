class_name InfoLine
extends RefCounted
## Eine Zeile der Dungeon-Info-Box: der Text, ob er eine Verbesserung oder einen Nachteil zeigt
## (Farbe), optional ein Farbpunkt (Affix) und ein Item-Symbol (Beute). Nach dem Bauen nie
## verändert.

enum Tone {
	NORMAL,
	## Ein Nachteil oder eine Einschränkung (gedämpftes Orange).
	WORSE,
	## Eine Verbesserung (Grün).
	BETTER,
	## Eine Zwischenüberschrift innerhalb eines Abschnitts.
	SUBHEADING,
}

## Der Text der Zeile.
var text: String
## Wie die Zeile gefärbt wird.
var tone: Tone = Tone.NORMAL
## Ein Farbpunkt vor dem Text (Affix); `has_swatch` sagt, ob es einen gibt.
var swatch_color: Color = Color.WHITE
var has_swatch: bool = false
## Das Symbol eines Items (`ItemDef.icon_ref`); leer = keins.
var icon_ref: String = ""


static func create(line_text: String, line_tone: Tone = Tone.NORMAL) -> InfoLine:
	var line := InfoLine.new()
	line.text = line_text
	line.tone = line_tone
	return line


## Dieselbe Zeile mit einem Farbpunkt.
func with_swatch(color: Color) -> InfoLine:
	swatch_color = color
	has_swatch = true
	return self


## Dieselbe Zeile mit dem Symbol eines Items.
func with_icon(item_icon_ref: String) -> InfoLine:
	icon_ref = item_icon_ref
	return self

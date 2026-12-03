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
## Eigene Schriftfarbe (zum Beispiel der Name eines Upgrades in der Farbe seiner Seltenheit);
## `has_color` sagt, ob es eine gibt. Sie schlägt die Farbe des Tons.
var color: Color = Color.WHITE
var has_color: bool = false
## Erklärung für das "i" hinter der Zeile (Tooltip beim Darüberfahren); leer = kein "i".
var tooltip: String = ""
## Eine Taste der Steuerung (PRD GUI-Untermenüs P16): Die Box zeigt sie als Plakette und daneben
## `key_effect` statt `text`; `text` bleibt der ganze Satz (Suche). Leer = keine Taste.
var key_text: String = ""
var key_effect: String = ""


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


## Dieselbe Zeile in dieser Schriftfarbe.
func with_color(font_color: Color) -> InfoLine:
	color = font_color
	has_color = true
	return self


## Dieselbe Zeile mit einem "i", dessen Tooltip diesen Text zeigt.
func with_tooltip(tooltip_text: String) -> InfoLine:
	tooltip = tooltip_text
	return self


## Dieselbe Zeile als Taste der Steuerung: `key` als Plakette, daneben `effect`.
func with_key(key: String, effect: String) -> InfoLine:
	key_text = key
	key_effect = effect
	return self


## Dieselbe Zeile mit dem Symbol eines Items.
func with_icon(item_icon_ref: String) -> InfoLine:
	icon_ref = item_icon_ref
	return self

class_name DamageNumberStyle
extends RefCounted
## Alles, was eine Schadenszahl-Art optisch ausmacht (`DamageNumberStyle` in damageNumbers.ts in
## TheIdle): ein Wert je Art, damit Anzeige und Tests dieselbe Quelle benutzen. Nach `create` wird
## das Objekt nie verändert. Es kommt aus der `DamageNumberConfig` (`get_style`).

## Farbe der Zahl.
var color: Color
## Schriftgröße in Pixeln.
var font_size_px: int
## Wie lange die Zahl zu sehen ist, in Millisekunden.
var duration_ms: float
## Anteil der Anzeigedauer (0 bis unter 1), in dem die Zahl voll deckend bleibt, bevor sie
## ausblendet. 0 = blendet von Anfang an aus.
var fade_start_fraction: float


static func create(
	number_color: Color, size_px: int, shown_for_ms: float, fade_start: float
) -> DamageNumberStyle:
	var style := DamageNumberStyle.new()
	style.color = number_color
	style.font_size_px = size_px
	style.duration_ms = shown_for_ms
	style.fade_start_fraction = fade_start
	return style

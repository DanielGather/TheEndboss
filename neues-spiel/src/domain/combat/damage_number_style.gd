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
## Zeichen vor der Zahl (z. B. „▲“ bei einer Schwäche); leer = keins.
var prefix: String = ""


static func create(
	number_color: Color,
	size_px: int,
	shown_for_ms: float,
	fade_start: float,
	text_prefix: String = ""
) -> DamageNumberStyle:
	var style := DamageNumberStyle.new()
	style.prefix = text_prefix
	style.color = number_color
	style.font_size_px = size_px
	style.duration_ms = shown_for_ms
	style.fade_start_fraction = fade_start
	return style


## Wie weit die Anzeige ist, 0 (neu) bis 1 (vorbei); davor und danach bleibt es bei 0 und 1.
func get_progress(age_ms: float) -> float:
	return clampf(age_ms / duration_ms, 0.0, 1.0)


## Die Deckkraft (`damageNumberAlpha` in damageNumbers.ts): bis `fade_start_fraction` der Dauer
## voll sichtbar, danach linear bis 0.
func get_alpha(age_ms: float) -> float:
	var progress := get_progress(age_ms)
	if progress <= fade_start_fraction:
		return 1.0
	return maxf(0.0, 1.0 - (progress - fade_start_fraction) / (1.0 - fade_start_fraction))

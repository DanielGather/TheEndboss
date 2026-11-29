class_name ItemArtPalette
extends RefCounted
## Die Farben eines Bilds, abgeleitet aus der Item-Farbe (`ItemDef.color`): Grundton, dunkler
## Schatten, heller Rand, dazu ein Zierton und der Akzent (Stein, Leuchten).

## Aufhellung des Grundtons: Die Item-Farben sind für Kachel-Hintergründe gedacht und zu dunkel,
## um sich als Bild von der Kachel abzuheben.
const MAIN_LIGHTEN: float = 0.2
const GOLD: Color = Color(0.86, 0.68, 0.28)
const SILVER: Color = Color(0.8, 0.8, 0.76)
const BONE: Color = Color(0.86, 0.83, 0.72)
const WOOD: Color = Color(0.45, 0.33, 0.22)
const LEATHER: Color = Color(0.3, 0.22, 0.17)
const VOID: Color = Color(0.06, 0.05, 0.1)

var main: Color
var dark: Color
var light: Color
## Zierton für Nähte, Schnallen und Kanten: Gold, bei warmen Grundtönen (Kupfer, Holz) Silber.
var trim: Color
## Akzent des Bilds: Stein eines Rings, Augen einer Kapuze, Kristalle eines Stabs.
var accent: Color


static func create(item_color: Color, accent_color: Color) -> ItemArtPalette:
	var palette := ItemArtPalette.new()
	palette.main = item_color.lightened(MAIN_LIGHTEN)
	palette.dark = item_color.darkened(0.35)
	palette.light = item_color.lightened(0.45)
	var is_warm := item_color.h < 0.14 and item_color.s > 0.25
	palette.trim = SILVER if is_warm else GOLD
	palette.accent = accent_color
	return palette

class_name WorkbenchShowStyle
extends RefCounted
## Wie die Werkbank das Schauspiel nach einem Wurf spielt (Item-Umbau Teil 3): welche Zeilen sich
## auflösen und neu erscheinen, welche dabei stehen bleiben und ruhig glühen, in welcher Farbe die
## Glut brennt, welcher Ton erklingt und ob ein hohes Tier eigenen Glanz bekommt. Ohne Angaben
## (`new()`) spielt es wie „Neu würfeln“. Nach dem Bauen nie verändert.

## Zeilen, die sich auflösen und neu erscheinen (0 = Grundwert); leer = alle Affixe.
var animated_rows: Array[int] = []
## Zeilen, die stehen bleiben und dabei ruhig glühen.
var steady_rows: Array[int] = []
## Farbe der Glut; durchsichtig = die Glut von „Neu würfeln“.
var ember: Color = Color.TRANSPARENT
## Ton des Wurfs (beim Zeigen der Auswahl: Ton des Aufleuchtens).
var sound: SoundEvent.Id = SoundEvent.Id.REFORGE_REROLL
## Bekommt ein hohes Tier eigenen Glanz, Funken und Ton? Nein, wenn die Tiers bleiben.
var marks_high_tiers: bool = true


static func create(
	accent: Color,
	event: SoundEvent.Id,
	changing_rows: Array[int],
	kept_rows: Array[int] = [],
	high_tiers: bool = true
) -> WorkbenchShowStyle:
	var style := WorkbenchShowStyle.new()
	style.ember = accent
	style.sound = event
	style.animated_rows = changing_rows.duplicate()
	style.steady_rows = kept_rows.duplicate()
	style.marks_high_tiers = high_tiers
	return style

class_name ItemIconDef
extends Resource
## Das Aussehen eines Item-Symbols: ein Eintrag je `icon_ref` in der `ItemIconConfig`. Hat der
## Eintrag ein Bild, zeigt `ItemIcon` das Bild; sonst den farbigen Platzhalter (Platzhalter-Art laut
## PRD Abschnitt 7 der Referenz: Farbe statt Grafik).

@export_group("Symbol")
## Der Verweis, den ein Item in `ItemDef.icon_ref` trägt (z. B. "ore-copper").
@export var icon_ref: String = ""
## Farbe des Platzhalters, solange es kein Bild gibt (und für den Fall, dass es verschwindet).
@export var placeholder_color: Color = Color("#999999")
## Das Bild des Items (24×24 px Pixel-Art, scharf gezeichnet). Leer = farbiger Platzhalter: Nur
## wenige Items haben ein Bild.
@export var texture: Texture2D = null


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Doppelte Einträge prüft `ItemIconConfig`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if icon_ref.is_empty():
		problems.append("icon_ref fehlt.")
	return problems

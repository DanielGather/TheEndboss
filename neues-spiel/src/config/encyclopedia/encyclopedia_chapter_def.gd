class_name EncyclopediaChapterDef
extends Resource
## Ein Kapitel der Enzyklopädie: sein Name, seine Seiten und ob es je Dungeon oder Boss gilt.

## Wovon die Seiten abhängen: von nichts, von Dungeon und Stufe oder von Boss und Stufe.
enum Subject { NONE, DUNGEON, BOSS }

@export_group("Kapitel")
## Name in der linken Leiste und Überschrift der Seite.
@export var title: String = ""
## Farbe der Reiter dieses Kapitels.
@export var accent_color: Color = Color.WHITE
## Die Seiten als Reiter, in dieser Reihenfolge (nur die, auf denen etwas steht).
@export var categories: Array[InfoSection.Category] = []
## Gelten die Seiten für einen Dungeon oder Boss? Dann stehen er und seine Stufe darüber zur Wahl.
@export var subject: Subject = Subject.NONE


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if title.strip_edges().is_empty():
		problems.append("title fehlt.")
	if categories.is_empty():
		problems.append("categories ist leer.")
	return problems

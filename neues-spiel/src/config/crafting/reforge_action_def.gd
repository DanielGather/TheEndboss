class_name ReforgeActionDef
extends Resource
## Ein Schritt der Werkbank in der Schmiede (PRD Item-Umschmieden 7): Neu würfeln, Sockel
## hinzufügen, Qualität neu würfeln. Die Werkbank zeigt die Schritte in der Reihenfolge der
## `ReforgeConfig`.

@export_group("Schritt")
## Stabile ID des Schritts, z. B. &"reroll". Pflicht, je Config einmal.
@export var id: StringName = &""
## Name des Schritts in der Werkbank, z. B. "Neu würfeln".
@export var display_name: String = ""
## Ein Satz, was der Schritt tut (Tooltip und Zeile unter dem Namen).
@export_multiline var description: String = ""

@export_group("Anzeige")
## Akzentfarbe des Schritts (Regel 14): Kachel-Schein, Auswahl-Marker. Als Textfarbe nur mit
## mindestens 4,5 : 1 Kontrast zum Hintergrund.
@export var accent_color: Color = Color(1.0, 0.6, 0.3)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if id == &"":
		problems.append("id darf nicht leer sein.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if description.strip_edges().is_empty():
		problems.append("description darf nicht leer sein.")
	return problems

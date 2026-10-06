class_name PauseMenuUiConfig
extends Resource
## Die Texte des Pausenmenüs (`PauseMenu`), das Boss-Kampf und Dungeon teilen. Die Referenz hat
## kein Pausenmenü, nur die Knöpfe "Aufgeben" (Boss) und "Verlassen" (Dungeon).

@export_group("Pause")
## Überschrift des Pausenmenüs.
@export var pause_title: String = "Pause"
## Knopf: den Lauf fortsetzen.
@export var resume_button: String = "Weiterspielen"
## Knopf: den Lauf aufgeben (im Boss-Kampf eine Niederlage, im Dungeon das Ende mit Beute).
@export var forfeit_button: String = "Aufgeben"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var texts: Dictionary[String, String] = {
		"pause_title": pause_title,
		"resume_button": resume_button,
		"forfeit_button": forfeit_button,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	return problems

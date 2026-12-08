class_name ElementCardWords
extends Resource
## Die Wörter eines Elements für Kartennamen mit Vorlage (PRD Karten, Builds und Entwicklungen 4.4):
## Aus „{element_adjective} Macht“ wird im Feuer-Lauf „Glühende Macht“, im Blitz-Lauf „Geladene
## Macht“. Maßgeblich ist das Element des Start-Zaubers im Lauf (mit Wechsel-Rune deren Element).

## Für welches Element die Wörter gelten (Feuer, Frost oder Blitz).
@export var element: Element.Kind = Element.Kind.FIRE
## Eigenschaftswort vor einem Nomen, Platzhalter `{element_adjective}`. Beispiel: "Glühende".
@export var adjective: String = ""
## Name der Flächen-Karte, Platzhalter `{element_area}`. Beispiel: "Weite Flammen".
@export var area: String = ""


## Setzt die Wörter in diese Vorlage ein.
func fill(template: String) -> String:
	return template.format({"element_adjective": adjective, "element_area": area})


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if element == Element.Kind.NONE:
		problems.append("element darf nicht NONE sein.")
	if adjective.is_empty():
		problems.append("adjective fehlt.")
	if area.is_empty():
		problems.append("area fehlt.")
	return problems

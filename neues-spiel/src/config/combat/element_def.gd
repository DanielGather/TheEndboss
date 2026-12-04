class_name ElementDef
extends Resource
## Ein Element für Oberfläche und Texte (PRD Elemente und Zustände 4.2): Name, Beschreibung, Symbol
## und Akzentfarbe (Regel 14). Wie Geschoss, Einschlag und Zustand aussehen, steht in `look`.

@export_group("Element")
## Welches Element das ist (Feuer, Frost oder Blitz; nie „ohne“).
@export var element: Element.Kind = Element.Kind.FIRE
## Name in der Oberfläche. Beispiel: Feuer.
@export var display_name: String = ""
## Ein Satz für Regeln-Fenster und Enzyklopädie: was das Element mit Gegnern macht.
@export_multiline var description: String = ""

@export_group("Aussehen")
## Akzentfarbe (Regel 14) für Schein, Marker und Hervorhebungen; deutlich anders als die der
## anderen Elemente und der Bosse. Text in dieser Farbe nur mit mindestens 4,5 : 1 Kontrast.
@export var accent_color: Color = Color.WHITE
## Symbol des Elements; leer, solange es keins gibt.
@export var icon: Texture2D = null
## Wie das Element im Kampf aussieht (Zustand am Körper, später Geschoss und Einschlag).
@export var look: ElementLook = null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if element == Element.Kind.NONE:
		problems.append("element darf nicht „ohne“ sein.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if description.strip_edges().is_empty():
		problems.append("description fehlt.")
	if accent_color.a <= 0.0:
		problems.append("accent_color ist durchsichtig.")
	if look == null:
		problems.append("look fehlt.")
	else:
		for look_problem in look.validate():
			problems.append("look: %s" % look_problem)
	return problems

class_name FormElementVariantDef
extends Resource
## Die Formen in einem Element (PRD Karten, Builds und Entwicklungen 11): Namen und Beschreibungen
## ihrer Karten (`texts`) und ihre Optik (`look`). Mechanik, Stufen und Werte bleiben die der
## Feuer-Formen; nur das Element der Treffer, der Zustand, die Anzeige und die Optik wechseln.
## Feuer braucht keinen Eintrag (die Optionen und Configs sind Feuer).

## Das Element dieser Formen (Blitz; Frost folgt in Phase B).
@export var element: Element.Kind = Element.Kind.LIGHTNING
## Je Karte der Formen der Name in diesem Element.
@export var texts: Array[FormOptionText] = []
## Wie die Formen in diesem Element aussehen.
@export var look: FormElementLook = FormElementLook.new()
## Zeile „Treffer je Schauer“ im Infokasten (statt „Meteore je Schauer“), mit `{count}`.
@export var strikes_format: String = ""


## Der Text dieser Option in diesem Element, oder `null`.
func find_text(option_id: String) -> FormOptionText:
	for text in texts:
		if text != null and text.option_id == option_id:
			return text
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if element == Element.Kind.NONE or element == Element.Kind.FIRE:
		problems.append("element: Feuer und ohne Element brauchen keine Formen-Variante.")
	var seen: Dictionary[String, bool] = {}
	for text in texts:
		if text == null:
			problems.append("texts: leerer Eintrag.")
			continue
		if seen.has(text.option_id):
			problems.append("texts: %s kommt doppelt vor." % text.option_id)
		seen[text.option_id] = true
		problems.append_array(text.validate())
	if look == null:
		problems.append("look fehlt.")
	else:
		for problem in look.validate():
			problems.append("look: " + problem)
	if not strikes_format.contains("{count}"):
		problems.append("strikes_format braucht {count}.")
	return problems

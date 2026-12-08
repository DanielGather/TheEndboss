class_name FormOptionText
extends Resource
## Wie eine Karte einer Form (Mantel, Welle, Schauer, ihre Wandlungen und Verschmelzungen) in einem
## Element heißt (PRD Karten, Builds und Entwicklungen 11). Die ID der Option bleibt; nur die
## Anzeige wechselt. Leere Felder lassen den Text der Option stehen.

## Die Option, deren Anzeige sich ändert (`AbilityUpgradeOption.id`).
@export var option_id: String = ""
## Name der Karte in diesem Element; leer = der Name der Option (z. B. mit Namensvorlage).
@export var label: String = ""
## Beschreibung der Karte in diesem Element.
@export_multiline var description: String = ""
## Symbol der Karte in diesem Element; leer = das Symbol der Option.
@export var icon: String = ""
## Hintergrundbild der Karte in diesem Element; leer = das Bild der Option.
@export var card_background: Texture2D
## Wie die Fähigkeit dieser Karte in Fähigkeitsleiste und Infokasten heißt (nur bei Karten, die
## eine Form freischalten oder verschmelzen); `null` = keine Fähigkeit.
@export var ability_display: AbilityDisplay = null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if option_id.strip_edges().is_empty():
		problems.append("option_id fehlt.")
	if description.strip_edges().is_empty():
		problems.append("%s: description fehlt." % option_id)
	if ability_display != null:
		for problem in ability_display.validate():
			problems.append("%s: ability_display: %s" % [option_id, problem])
		if ability_display.display_name != label:
			problems.append("%s: ability_display heißt anders als die Karte." % option_id)
	return problems

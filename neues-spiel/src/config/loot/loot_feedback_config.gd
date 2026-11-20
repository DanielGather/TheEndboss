class_name LootFeedbackConfig
extends Resource
## Rückmeldungen zur Beute (PRD_Beute_Fortschrittskette 6 und 10). Bisher der Einmal-Hinweis beim
## ersten Eisenerz im Spielstand; Sounds und die Schwelle für „selten“ kommen in Etappe 6.

@export_group("Erstes Eisenerz")
## Bei diesem Item erscheint einmal im Spielstand der Hinweis im Ergebnisfenster (Item-ID).
@export var first_iron_item_id: String = "raw_ore_iron"
## Der Hinweis beim ersten Fund, im Ergebnisfenster des Dungeon-Laufs oder Boss-Kampfs.
@export_multiline var first_iron_hint_text: String = (
	"Eisenerz gefunden! Schmelze es ab Schmelze-Level 10" + " zu Eisenbarren."
)


## Prüft sich selbst (Regel 8). Ob es das Item gibt, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if first_iron_item_id.is_empty():
		problems.append("first_iron_item_id fehlt.")
	if first_iron_hint_text.strip_edges().is_empty():
		problems.append("first_iron_hint_text fehlt.")
	return problems

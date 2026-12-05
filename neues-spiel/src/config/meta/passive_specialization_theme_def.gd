class_name PassiveSpecializationThemeDef
extends Resource
## Ein Thema der Meisterschaften (PRD Berufungen und Passivbaum 5.4), z. B. „Angriff“: Jeder Cluster
## gehört zu einem Thema (`PassiveClusterDef.specialization_theme`). Wer mindestens einen großen
## Knoten des Themas vergeben hat, wählt eine der drei Meisterschaften; ohne großen Knoten ruht die
## Wahl (sie bleibt gespeichert und wirkt wieder, sobald einer vergeben ist).

## So viele Meisterschaften hat jedes Thema.
const OPTION_COUNT: int = 3

@export_group("Anzeige")
## Stabile Kennung in snake_case; so steht die Wahl im Spielstand. Nicht umbenennen.
@export var id: StringName = &""
## Name des Themas, z. B. "Angriff".
@export var display_name: String = ""
## Akzentfarbe des Themas (Regel 14): Wahl-Karte, Zeichen am großen Knoten. Als Textfarbe nur mit
## genug Kontrast.
@export var accent_color: Color = Color.WHITE

@export_group("Meisterschaften")
## Die drei Meisterschaften des Themas, in der Reihenfolge der Anzeige (A, B, C).
@export var options: Array[PassiveSpecializationDef] = []


## Die Meisterschaft mit dieser Kennung oder `null`.
func find_option(option_id: StringName) -> PassiveSpecializationDef:
	for option in options:
		if option != null and option.id == option_id:
			return option
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var snake_case := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	if snake_case.search(String(id)) == null:
		problems.append('id muss snake_case sein (ist "%s").' % id)
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if options.size() != OPTION_COUNT:
		problems.append(
			"options braucht genau %d Einträge (hat %d)." % [OPTION_COUNT, options.size()]
		)
	for option in options:
		if option == null:
			problems.append("options enthält einen leeren Eintrag.")
			continue
		for problem in option.validate():
			problems.append("options[%s]: %s" % [option.id, problem])
	return problems

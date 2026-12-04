class_name PassiveSpecializationDef
extends Resource
## Eine Meisterschaft des Passivbaums (PRD Berufungen und Passivbaum 5.4): eine von drei Wahlen
## eines Themas. Sie kostet keinen Punkt; was sie gibt, steht im `bonus` (meist Regeln der Figur,
## `PassiveRuleDef`), sein Text ist der Text der Meisterschaft. Im Code heißt sie
## „Specialization“, weil „Mastery“ die Feuerball-Talente sind.

@export_group("Anzeige")
## Stabile Kennung in snake_case; so steht die Wahl im Spielstand. Nicht umbenennen.
@export var id: StringName = &""
## Name der Meisterschaft, z. B. "Wuchtwurf".
@export var display_name: String = ""
## Wirkt sie nur im Dungeon (z. B. weil es im Boss-Kampf keine Level-ups gibt)? Die Anzeige sagt
## es dann dazu.
@export var dungeon_only: bool = false

@export_group("Wirkung")
## Was die Meisterschaft gibt; `bonus.description` ist ihr Text für den Spieler (Pflicht).
@export var bonus: PassiveNodeBonus


## Der Text für den Spieler (aus dem Bonus).
func get_description() -> String:
	return bonus.description if bonus != null else ""


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var snake_case := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	if snake_case.search(String(id)) == null:
		problems.append('id muss snake_case sein (ist "%s").' % id)
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if bonus == null:
		problems.append("bonus fehlt.")
		return problems
	if bonus.description.strip_edges().is_empty():
		problems.append("bonus.description fehlt.")
	for problem in bonus.validate():
		problems.append("bonus: %s" % problem)
	return problems

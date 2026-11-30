class_name PassiveKeystoneDef
extends Resource
## Ein Schlüsselknoten des Passivbaums (PRD Stäbe/Runen/Passivbaum 7.5): liegt am Außenrand hinter
## seinem Cluster und ändert, wie der Charakter spielt (ein Vorteil gegen einen Preis).

@export_group("Anzeige")
## Stabile Kennung in snake_case; der Knoten im Spielstand heißt "keystone:<id>". Nicht umbenennen.
@export var id: StringName = &""
## Name des Schlüsselknotens.
@export var display_name: String = ""
## Was er tut, für den Spieler.
@export_multiline var description: String = ""

@export_group("Lage")
## Der Cluster (`PassiveClusterDef.id`), hinter dem er liegt.
@export var attach_cluster_id: StringName = &""

@export_group("Wirkung")
## Was er gibt: flache Werte, Prozent-Werte, Effekte.
@export var bonus: PassiveNodeBonus


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var snake_case := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	if snake_case.search(String(id)) == null:
		problems.append('id muss snake_case sein (ist "%s").' % id)
	if display_name.strip_edges().is_empty():
		problems.append("display_name darf nicht leer sein.")
	if description.strip_edges().is_empty():
		problems.append("description darf nicht leer sein.")
	if String(attach_cluster_id).is_empty():
		problems.append("attach_cluster_id fehlt.")
	if bonus == null:
		problems.append("bonus fehlt.")
	else:
		for problem in bonus.validate():
			problems.append("bonus: %s" % problem)
	return problems

class_name PassiveSocketDef
extends Resource
## Eine Fassung des Passivbaums (PRD Stäbe/Runen/Passivbaum 7.7): Sie ersetzt den ersten Wegknoten
## zwischen zwei Nachbar-Clustern, kostet einen Punkt wie jeder Knoten und gibt selbst nichts. In
## eine vergebene Fassung prägt der Juwelier ein 1×1-Relikt.

## Stabile Kennung in snake_case; der Knoten im Spielstand heißt "socket:<id>". Nicht umbenennen.
@export var id: StringName = &""
## Die zwei Cluster (`PassiveClusterDef.id`), auf deren Weg die Fassung liegt. Sie müssen Nachbarn
## im selben Ring sein.
@export var between_cluster_ids: Array[StringName] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var snake_case := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	if snake_case.search(String(id)) == null:
		problems.append('id muss snake_case sein (ist "%s").' % id)
	if between_cluster_ids.size() != 2 or between_cluster_ids[0] == between_cluster_ids[1]:
		problems.append("between_cluster_ids braucht genau zwei verschiedene Cluster.")
	return problems

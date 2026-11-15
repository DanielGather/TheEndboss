class_name PassiveTreeConfig
extends Resource
## Charakter-Level und Passivbaum (Wunsch von Daniel vom 15.11.2026): Jeder Kill gibt dem
## Charakter EP, jedes Level-up einen Punkt, Punkte kommen in Knoten des Baums. Der Baum besteht
## aus Gruppen (`PassiveClusterDef`) um einen Startknoten; `PassiveTree` baut daraus Knoten und
## Verbindungen.

@export_group("Charakter-Level")
## EP je Kill (Dungeon und Boss-Ziele; größer als 0). Beispiel: 1.
@export var xp_per_kill: float = 1.0
## EP vom Level zum nächsten (Index 0 = Level 1 zu 2), jeder Eintrag mindestens 1. Läuft die Liste
## aus, gilt der letzte Eintrag weiter.
@export var xp_per_level: Array[int] = [20, 30, 45, 60, 80, 100, 125, 150, 180, 220]
## Punkte je Level-up (mindestens 1). Beispiel: 1.
@export var points_per_level: int = 1
## Höchstes Level (mindestens 1). Beispiel: 100.
@export var max_level: int = 100

@export_group("Baum")
## Name des Startknotens.
@export var start_name: String = "Ursprung"
## Was der Startknoten ist, für den Spieler.
@export_multiline var start_description: String = "Hier beginnt dein Baum. Er ist immer vergeben."
## Die Gruppen des Baums. Nachbarn in dieser Liste werden außen verbunden (die letzte mit der
## ersten), wenn ihre Ringe nah genug beieinander liegen.
@export var clusters: Array[PassiveClusterDef] = []

@export_group("Anordnung")
## Radius des Rings kleiner Knoten um den großen Knoten in Einheiten (größer als 0). Beispiel: 72.
@export var ring_radius: float = 72.0
## Abstand des Schlüsselknotens hinter dem großen Knoten in Einheiten (größer als 0).
## Beispiel: 150.
@export var keystone_distance: float = 150.0
## So weit dürfen zwei Ringe benachbarter Gruppen auseinander sein, damit sie verbunden werden, in
## Einheiten (mindestens 0). Beispiel: 380.
@export var cross_link_max_distance: float = 380.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("xp_per_kill", xp_per_kill))
	if xp_per_level.is_empty():
		problems.append("xp_per_level braucht mindestens einen Eintrag.")
	for xp in xp_per_level:
		if xp < 1:
			problems.append("xp_per_level: jeder Eintrag mindestens 1 (ist %d)." % xp)
	if points_per_level < 1:
		problems.append("points_per_level muss mindestens 1 sein (ist %d)." % points_per_level)
	if max_level < 1:
		problems.append("max_level muss mindestens 1 sein (ist %d)." % max_level)
	if start_name.strip_edges().is_empty():
		problems.append("start_name darf nicht leer sein.")
	for value_name: String in ["ring_radius", "keystone_distance"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("cross_link_max_distance", cross_link_max_distance)
	)
	var seen_ids: Dictionary[StringName, bool] = {}
	for cluster in clusters:
		if cluster == null:
			problems.append("clusters enthält einen leeren Eintrag.")
			continue
		if seen_ids.has(cluster.id):
			problems.append('clusters: die id "%s" kommt doppelt vor.' % cluster.id)
		seen_ids[cluster.id] = true
		for problem in cluster.validate():
			problems.append("clusters[%s]: %s" % [cluster.id, problem])
	return problems

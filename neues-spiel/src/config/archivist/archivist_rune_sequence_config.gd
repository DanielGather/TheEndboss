class_name ArchivistRuneSequenceConfig
extends Resource
## Die Runenfolge (PRD Boss4_Archivar, Abschnitt 5.3): ein Raster, dessen Felder der Reihe nach
## leuchten und dann in dieser Reihenfolge die einzigen sicheren sind.

@export_group("Phasen")
## Die Werte in Phase 1, 2 und 3.
@export var phases: Array[ArchivistRunePhaseConfig]

@export_group("Feld")
## Kantenlänge eines Felds in Kacheln.
@export var field_tiles: int = 3
## Deckkraft leuchtender Felder außerhalb des Lichts (Phase 3).
@export var unlit_alpha: float = 0.15

@export_group("Ablauf")
## Dauer der Ansage in Sekunden.
@export var announce_s: float = 2.0
## Zeit zum Sammeln nach dem Zeigen in Sekunden.
@export var gather_s: float = 2.5
## So lange vor jeder Welle zieht sich der Ring zusammen (Sekunden).
@export var ring_s: float = 0.35
## So lange bleiben verbrannte Felder sichtbar (Sekunden).
@export var burn_s: float = 1.5

@export_group("Kürzung")
## Kürzeste Folge.
@export var min_length: int = 4
## Bei weniger heilen Feldern wird die Folge um so viele Schritte kürzer.
@export var min_intact_fields: int = 8
## So breit (Einheiten, halbe Breite) muss der gerade Weg zwischen zwei Schritten heil sein.
@export var walk_clearance: float = 20.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_range_problems("unlit_alpha", unlit_alpha, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_positive_problems("announce_s", announce_s))
	problems.append_array(ConfigChecks.find_positive_problems("gather_s", gather_s))
	problems.append_array(ConfigChecks.find_positive_problems("ring_s", ring_s))
	problems.append_array(ConfigChecks.find_non_negative_problems("burn_s", burn_s))
	problems.append_array(ConfigChecks.find_positive_problems("walk_clearance", walk_clearance))
	if phases.size() != 3:
		problems.append("phases braucht 3 Einträge (ist %d)." % phases.size())
	for index in phases.size():
		if phases[index] == null:
			problems.append("phases[%d] fehlt." % index)
			continue
		for problem in phases[index].validate():
			problems.append("phases[%d]: %s" % [index, problem])
	if field_tiles < 1:
		problems.append("field_tiles muss mindestens 1 sein (ist %d)." % field_tiles)
	if min_length < 1:
		problems.append("min_length muss mindestens 1 sein (ist %d)." % min_length)
	if min_intact_fields < 1:
		problems.append("min_intact_fields muss mindestens 1 sein (ist %d)." % min_intact_fields)
	return problems

class_name ArchivistMovementConfig
extends Resource
## Die Bewegung des Archivars (PRD Boss4_Archivar, Abschnitt 5.11): Er hält Abstand zur Figur und
## bleibt in der Mitte der Arena.

@export_group("Bewegung")
## Tempo in Einheiten pro Sekunde.
@export var speed: float = 90.0
## So lange (Sekunden) dauern Anfahren und Abbremsen.
@export var accel_s: float = 0.3
## Näher als das (Einheiten) weicht er der Figur aus.
@export var min_distance: float = 250.0
## Weiter als das (Einheiten) folgt er der Figur.
@export var max_distance: float = 450.0
## Anteil von Breite und Höhe der Arena, in dessen Mitte er bleibt (0 bis 1).
@export var middle_share: float = 0.333333

@export_group("Runenfolge")
## Tempo (Einheiten pro Sekunde), mit dem er das Raster einer Runenfolge verlässt.
@export var rune_exit_speed: float = 240.0
## So weit (Einheiten) steht seine Mitte danach neben dem Raster.
@export var rune_clearance: float = 110.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("speed", speed))
	problems.append_array(ConfigChecks.find_positive_problems("accel_s", accel_s))
	problems.append_array(ConfigChecks.find_positive_problems("min_distance", min_distance))
	problems.append_array(ConfigChecks.find_positive_problems("max_distance", max_distance))
	problems.append_array(ConfigChecks.find_positive_problems("rune_exit_speed", rune_exit_speed))
	problems.append_array(ConfigChecks.find_positive_problems("rune_clearance", rune_clearance))
	problems.append_array(ConfigChecks.find_range_problems("middle_share", middle_share, 0.0, 1.0))
	if max_distance <= min_distance:
		problems.append("max_distance muss größer als min_distance sein (ist %s)." % max_distance)
	return problems

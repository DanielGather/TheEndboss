class_name ArchivistRunePhaseConfig
extends Resource
## Die Runenfolge in einer Phase (PRD Boss4_Archivar, Abschnitt 5.3).

@export_group("Raster")
## Kachel links oben im Raster.
@export var origin_tile: Vector2i = Vector2i(14, 6)
## Felder je Seite des Rasters.
@export var grid_size: int = 3

@export_group("Folge")
## Schritte der Folge.
@export var length: int = 4
## Chance auf eine rückwärts gespielte Folge (0 bis 1).
@export var reverse_chance: float = 0.0
## Leuchtzeit je Feld in Sekunden.
@export var light_s: float = 0.6
## Größter Abstand zweier Schritte in Feldern (auch schräg).
@export var max_step_fields: int = 1
## Abstand zweier Wellen in Sekunden.
@export var wave_gap_s: float = 1.3

@export_group("Termine")
## Erste Folge nach Phasenbeginn in Sekunden.
@export var first_s: float = 30.0
## Abstand zweier Folgen in Sekunden.
@export var interval_s: float = 60.0
## Höchstens so viele Folgen in der Phase (0 = unbegrenzt).
@export var max_count: int = 2


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_range_problems("reverse_chance", reverse_chance, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_positive_problems("light_s", light_s))
	problems.append_array(ConfigChecks.find_positive_problems("wave_gap_s", wave_gap_s))
	problems.append_array(ConfigChecks.find_positive_problems("first_s", first_s))
	problems.append_array(ConfigChecks.find_positive_problems("interval_s", interval_s))
	if grid_size < 2:
		problems.append("grid_size muss mindestens 2 sein (ist %d)." % grid_size)
	if length < 1:
		problems.append("length muss mindestens 1 sein (ist %d)." % length)
	if max_step_fields < 1:
		problems.append("max_step_fields muss mindestens 1 sein (ist %d)." % max_step_fields)
	if max_count < 0:
		problems.append("max_count muss mindestens 0 sein (ist %d)." % max_count)
	return problems

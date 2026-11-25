class_name ArchivistFloorCollapseConfig
extends Resource
## Die zerbrechende Arena in Phase 2 (PRD Boss4_Archivar, Abschnitt 5.5).

@export_group("Platten")
## Kantenlänge einer Platte in Kacheln.
@export var plate_tiles: int = 3
## Breite der Platten am Rand in Kacheln.
@export var edge_plate_tiles: int = 4
## Anzahl der Platten waagerecht und senkrecht.
@export var plate_grid: Vector2i = Vector2i(12, 7)

@export_group("Schlag")
## Abstand zweier Schläge in Sekunden.
@export var interval_s: float = 16.0
## Erster Schlag nach Phasenbeginn in Sekunden.
@export var first_s: float = 5.0
## Platten, die ein Schlag zerbricht.
@export var plates_per_strike: int = 5
## Warnzeit in Sekunden.
@export var warning_s: float = 2.5
## Höchster Anteil der Platten, die gleichzeitig Abgrund sind.
@export var max_void_share: float = 0.45

@export_group("Wiederaufbau")
## Ab dieser Zeit in der Phase setzt ein Schlag Platten wieder zusammen (Sekunden).
@export var rebuild_from_s: float = 60.0
## Platten, die ein Schlag wieder zusammensetzt.
@export var rebuild_plates: int = 2
## Dauer des Zusammensetzens in Sekunden.
@export var rebuild_s: float = 1.5

@export_group("Sturz")
## Anteil des maximalen Lebens, den ein Sturz kostet.
@export var fall_hp_share: float = 0.4
## Unverwundbarkeit nach einem Sturz in Sekunden.
@export var fall_invulnerability_s: float = 1.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("interval_s", interval_s))
	problems.append_array(ConfigChecks.find_positive_problems("first_s", first_s))
	problems.append_array(ConfigChecks.find_positive_problems("warning_s", warning_s))
	problems.append_array(
		ConfigChecks.find_range_problems("max_void_share", max_void_share, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("rebuild_from_s", rebuild_from_s))
	problems.append_array(ConfigChecks.find_positive_problems("rebuild_s", rebuild_s))
	problems.append_array(
		ConfigChecks.find_range_problems("fall_hp_share", fall_hp_share, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("fall_invulnerability_s", fall_invulnerability_s)
	)
	if plate_tiles < 1:
		problems.append("plate_tiles muss mindestens 1 sein (ist %d)." % plate_tiles)
	if edge_plate_tiles < 1:
		problems.append("edge_plate_tiles muss mindestens 1 sein (ist %d)." % edge_plate_tiles)
	if plates_per_strike < 1:
		problems.append("plates_per_strike muss mindestens 1 sein (ist %d)." % plates_per_strike)
	if rebuild_plates < 0:
		problems.append("rebuild_plates muss mindestens 0 sein (ist %d)." % rebuild_plates)
	if plate_grid.x < 1 or plate_grid.y < 1:
		problems.append("plate_grid muss mindestens 1 × 1 sein (ist %s)." % plate_grid)
	return problems

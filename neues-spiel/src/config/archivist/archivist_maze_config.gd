class_name ArchivistMazeConfig
extends Resource
## Das Labyrinth (PRD Boss4_Archivar, Abschnitt 5.9). Das Zeitlimit steht in der Timeline.

@export_group("Aufbau")
## Breite eines Gangs in Kacheln.
@export var cell_tiles: int = 2
## Dicke einer Wand in Kacheln.
@export var wall_tiles: int = 1
## Anteil der inneren Wände, die entfernt werden.
@export var loop_share: float = 0.05
## Anteil der übrigen inneren Wände, durch die man blinken kann.
@export var blink_wall_share: float = 0.15
## Anteil des Zeitlimits, den der kürzeste Weg höchstens braucht.
@export var max_path_share: float = 0.6
## Kürzester erlaubter kürzester Weg in Einheiten (ohne Blink).
@export var min_path_length: float = 4200.0
## Längster erlaubter kürzester Weg in Einheiten (ohne Blink).
@export var max_path_length: float = 6000.0
## So oft würfelt er neu, wenn der Weg zu kurz oder zu lang ist; danach gilt der passendste.
@export var max_attempts: int = 50
## Wo die Figur nach dem Ausgang in der Arena steht.
@export var return_position: Vector2 = Vector2(912.0, 888.0)

@export_group("Suchstrahl")
## So lange nach dem Eintritt erscheint er (Sekunden).
@export var beam_delay_s: float = 2.0
## Tempo in Einheiten pro Sekunde.
@export var beam_speed: float = 170.0
## Radius in Einheiten.
@export var beam_radius: float = 72.0
## Anteil des maximalen Lebens je Berührung.
@export var beam_hp_share: float = 0.35
## Unverwundbarkeit nach einer Berührung in Sekunden.
@export var beam_invulnerability_s: float = 1.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_range_problems("loop_share", loop_share, 0.0, 1.0))
	problems.append_array(
		ConfigChecks.find_range_problems("blink_wall_share", blink_wall_share, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("max_path_share", max_path_share, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("beam_delay_s", beam_delay_s))
	problems.append_array(ConfigChecks.find_positive_problems("beam_speed", beam_speed))
	problems.append_array(ConfigChecks.find_positive_problems("beam_radius", beam_radius))
	problems.append_array(
		ConfigChecks.find_range_problems("beam_hp_share", beam_hp_share, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("beam_invulnerability_s", beam_invulnerability_s)
	)
	problems.append_array(ConfigChecks.find_positive_problems("max_path_length", max_path_length))
	if min_path_length < 0.0 or min_path_length >= max_path_length:
		problems.append("min_path_length muss zwischen 0 und max_path_length liegen.")
	if max_attempts < 1:
		problems.append("max_attempts muss mindestens 1 sein (ist %d)." % max_attempts)
	if cell_tiles < 1:
		problems.append("cell_tiles muss mindestens 1 sein (ist %d)." % cell_tiles)
	if wall_tiles < 1:
		problems.append("wall_tiles muss mindestens 1 sein (ist %d)." % wall_tiles)
	return problems

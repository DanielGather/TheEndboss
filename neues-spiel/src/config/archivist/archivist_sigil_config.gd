class_name ArchivistSigilConfig
extends Resource
## Zeichen merken (PRD Boss4_Archivar, Abschnitt 5.4).

@export_group("Termine")
## Abstand zweier Zeichen in Sekunden.
@export var interval_s: float = 45.0
## Erstes Zeichen in Phase 2 nach Phasenbeginn in Sekunden.
@export var first_s_decay: float = 30.0
## Erstes Zeichen in Phase 3 nach Phasenbeginn in Sekunden.
@export var first_s_darkness: float = 35.0
## Zeit zwischen der Ansage und dem Zeichen in Sekunden.
@export var announce_s: float = 1.0
## So lange ist das Zeichen zu sehen (Sekunden).
@export var show_s: float = 0.7
## Zeit zwischen Zeichen und Kristallen in Sekunden.
@export var delay_s: float = 20.0
## Zeit zum Zerstören des richtigen Kristalls in Sekunden.
@export var window_s: float = 8.0

@export_group("Kristalle")
## Anzahl verschiedener Zeichen.
@export var sign_count: int = 6
## Anzahl der Kristalle.
@export var crystal_count: int = 4
## Treffer, bis ein Kristall zerbricht.
@export var hits: int = 3
## Mindestabstand der Kristalle zum Rand der Arena in Einheiten (ihr Zeichen bleibt so zu sehen).
@export var min_edge_distance: float = 150.0
## Radius des Trefferkreises in Einheiten.
@export var hit_radius: float = 36.0
## Mindestabstand zweier Kristalle in Einheiten.
@export var min_crystal_distance: float = 300.0
## Mindestabstand zur Figur in Einheiten.
@export var min_player_distance: float = 200.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("interval_s", interval_s))
	problems.append_array(ConfigChecks.find_positive_problems("first_s_decay", first_s_decay))
	problems.append_array(ConfigChecks.find_positive_problems("first_s_darkness", first_s_darkness))
	problems.append_array(ConfigChecks.find_positive_problems("show_s", show_s))
	problems.append_array(ConfigChecks.find_positive_problems("delay_s", delay_s))
	problems.append_array(ConfigChecks.find_positive_problems("window_s", window_s))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("min_crystal_distance", min_crystal_distance)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("min_player_distance", min_player_distance)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("announce_s", announce_s))
	problems.append_array(ConfigChecks.find_positive_problems("hit_radius", hit_radius))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("min_edge_distance", min_edge_distance)
	)
	if crystal_count < 2:
		problems.append("crystal_count muss mindestens 2 sein (ist %d)." % crystal_count)
	if hits < 1:
		problems.append("hits muss mindestens 1 sein (ist %d)." % hits)
	if sign_count < crystal_count:
		problems.append("sign_count muss mindestens crystal_count sein (ist %d)." % sign_count)
	return problems

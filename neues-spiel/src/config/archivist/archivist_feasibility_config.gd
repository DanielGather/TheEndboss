class_name ArchivistFeasibilityConfig
extends Resource
## Die Grenzen der Schaffbarkeits-Prüfung (PRD Boss4_Archivar, Abschnitt 12).

@export_group("Grenzen")
## Höchster Tempo-Faktor aller Stufen (Hastig).
@export var max_speed_factor: float = 1.15
## Reserve auf die Laufzeit zum nächsten Runenfeld.
@export var step_reserve: float = 1.15
## Laufzeit je Siegel in Sekunden.
@export var seal_walk_s: float = 3.0
## Anteil des Lauftempos, unter dem die Kamera bleibt.
@export var corridor_speed_share: float = 0.85
## Anteil des Lauftempos, unter dem der Suchstrahl bleibt.
@export var beam_speed_share: float = 0.5
## Zeit zwischen Auftauchen im Licht und Treffer in Sekunden.
@export var min_light_reaction_s: float = 0.6
## Anteil der Zeit, in der die Figur in Phase 3 schießt.
@export var phase_three_uptime: float = 0.5
## Höchster erlaubter Anteil Abgrund.
@export var max_void_share: float = 0.45
## Kürzeste erlaubte Runenfolge auf zerbrochenem Boden.
@export var min_rune_steps: int = 4


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("max_speed_factor", max_speed_factor))
	problems.append_array(ConfigChecks.find_positive_problems("step_reserve", step_reserve))
	problems.append_array(ConfigChecks.find_non_negative_problems("seal_walk_s", seal_walk_s))
	problems.append_array(
		ConfigChecks.find_range_problems("corridor_speed_share", corridor_speed_share, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("beam_speed_share", beam_speed_share, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("min_light_reaction_s", min_light_reaction_s)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("phase_three_uptime", phase_three_uptime, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("max_void_share", max_void_share, 0.0, 1.0)
	)
	if min_rune_steps < 1:
		problems.append("min_rune_steps muss mindestens 1 sein (ist %d)." % min_rune_steps)
	return problems

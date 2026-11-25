class_name ArchivistTierTuning
extends Resource
## Feinschliff der Mechaniken für eine Stufe (PRD Boss4_Archivar, Abschnitt 10).

@export_group("Feinschliff")
## Zusätzliche Schritte der Runenfolge.
@export var rune_length_bonus: int = 0
## So lange ist das Zeichen zu sehen (Sekunden).
@export var sigil_show_s: float = 1.0
## Leuchtzeit je Siegel beim Zeigen der Reihenfolge (Sekunden).
@export var seal_order_step_s: float = 0.75
## Lichtkreis um die Figur in Einheiten.
@export var light_radius: float = 170.0
## Tempo des Suchstrahls in Einheiten pro Sekunde.
@export var maze_beam_speed: float = 150.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("sigil_show_s", sigil_show_s))
	problems.append_array(
		ConfigChecks.find_positive_problems("seal_order_step_s", seal_order_step_s)
	)
	problems.append_array(ConfigChecks.find_positive_problems("light_radius", light_radius))
	problems.append_array(ConfigChecks.find_positive_problems("maze_beam_speed", maze_beam_speed))
	if rune_length_bonus < 0:
		problems.append("rune_length_bonus muss mindestens 0 sein (ist %d)." % rune_length_bonus)
	return problems

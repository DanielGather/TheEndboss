class_name ArchivistMirrorShieldConfig
extends Resource
## Das Spiegelschild (PRD Boss4_Archivar, Abschnitt 5.2).

@export_group("Spiegelschild")
## Abstand zweier Schilde in Phase 1, 2 und 3 in Sekunden.
@export var interval_s_by_phase: Array[float] = [35.0, 28.0, 25.0]
## Erstes Schild nach Phasenbeginn in Sekunden.
@export var first_s: float = 20.0
## Dauer der Ansage in Sekunden.
@export var announce_s: float = 1.0
## Dauer des Schilds in Sekunden.
@export var active_s: float = 4.0
## Anteil des maximalen Lebens, den ein zurückgeworfener Feuerball kostet.
@export var reflect_hp_share: float = 0.1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if interval_s_by_phase.size() != 3:
		problems.append(
			"interval_s_by_phase braucht 3 Werte (ist %d)." % interval_s_by_phase.size()
		)
	for entry in interval_s_by_phase:
		problems.append_array(ConfigChecks.find_positive_problems("interval_s_by_phase", entry))
	problems.append_array(ConfigChecks.find_positive_problems("first_s", first_s))
	problems.append_array(ConfigChecks.find_positive_problems("announce_s", announce_s))
	problems.append_array(ConfigChecks.find_positive_problems("active_s", active_s))
	problems.append_array(
		ConfigChecks.find_range_problems("reflect_hp_share", reflect_hp_share, 0.0, 1.0)
	)
	return problems

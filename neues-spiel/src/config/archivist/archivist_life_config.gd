class_name ArchivistLifeConfig
extends Resource
## Leben, Skalierung mit der Ausrüstung und Phasengrenzen des Archivars (PRD Boss4_Archivar,
## Abschnitt 3).

@export_group("Leben")
## Grundleben, vor Skalierung und Stufe.
@export var max_hp: float = 380.0
## Wie viel vom Mehrschaden der Ausrüstung sein Leben aufhebt (0 bis 1).
@export var hp_scaling_share: float = 0.85
## Wie viel vom Mehrleben der Ausrüstung der Schaden seiner Grundangriffe aufhebt (0 bis 1).
@export var damage_scaling_share: float = 0.85
## Lebensanteil, unter den er in Phase 1 und in Phase 2 nicht sinkt.
@export var phase_floors: Array[float] = [0.7, 0.4]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("max_hp", max_hp))
	problems.append_array(
		ConfigChecks.find_range_problems("hp_scaling_share", hp_scaling_share, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("damage_scaling_share", damage_scaling_share, 0.0, 1.0)
	)
	if phase_floors.size() != 2:
		problems.append("phase_floors braucht 2 Werte (ist %d)." % phase_floors.size())
	elif not (
		0.0 < phase_floors[1] and phase_floors[1] < phase_floors[0] and phase_floors[0] < 1.0
	):
		problems.append("phase_floors müssen zwischen 0 und 1 fallen (sind %s)." % [phase_floors])
	return problems

class_name ArchivistBoltConfig
extends Resource
## Der Grundangriff „Runengeschoss“ (PRD Boss4_Archivar, Abschnitt 5.1): ein Fächer aus der
## umgefärbten Arkankugel, je Phase mit eigenem Takt und Tempo.

@export_group("Geschosse")
## Der Fächer in Phase 1.
@export var opening: WarlockArcaneOrbConfig
## Der Fächer während der Siegel (Zwischenphase 1).
@export var seals: WarlockArcaneOrbConfig
## Der Fächer in Phase 2.
@export var decay: WarlockArcaneOrbConfig
## Der Fächer in Phase 3.
@export var darkness: WarlockArcaneOrbConfig

@export_group("Runenfolge")
## Anteil der Schussrate während der Wellen der Runenfolge in Phase 1, 2 und 3 (0 = Pause).
@export var rate_during_waves: Array[float] = [0.0, 0.5, 0.5]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []

	var orbs: Dictionary[String, WarlockArcaneOrbConfig] = {
		"opening": opening, "seals": seals, "decay": decay, "darkness": darkness
	}
	for orb_name in orbs:
		if orbs[orb_name] == null:
			problems.append("%s fehlt." % orb_name)
			continue
		for problem in orbs[orb_name].validate():
			problems.append("%s: %s" % [orb_name, problem])
	if rate_during_waves.size() != 3:
		problems.append("rate_during_waves braucht 3 Werte (ist %d)." % rate_during_waves.size())
	for rate in rate_during_waves:
		problems.append_array(ConfigChecks.find_range_problems("rate_during_waves", rate, 0.0, 1.0))
	return problems


## Der Fächer dieser Phase; `null` im Korridor und im Labyrinth.
func get_for_phase(phase: ArchivistPhase.Phase) -> WarlockArcaneOrbConfig:
	match phase:
		ArchivistPhase.Phase.OPENING:
			return opening
		ArchivistPhase.Phase.SEALS:
			return seals
		ArchivistPhase.Phase.DECAY:
			return decay
		ArchivistPhase.Phase.DARKNESS:
			return darkness
	return null

class_name MilestoneConfig
extends Resource
## Alle Meilensteine (PRD Account-Meilensteine 4.2), aufsteigend nach `required_kills`. Die Liste
## ist frei erweiterbar: einfach weitere Einträge anhängen (Muster der PRD: Kills mal 2,5, alle zwei
## Stufen ein Punkt mehr). Es gibt keine Formel im Code.

## Die Meilensteine, streng aufsteigend nach `required_kills` (keine doppelte Schwelle).
@export var milestones: Array[MilestoneDef] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Eintrag gültig, die Schwellen streng
## aufsteigend (eine unsortierte oder doppelte Schwelle meldet sich hier, PRD 9).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if milestones.is_empty():
		problems.append("milestones ist leer.")
	var previous_kills := 0
	for index in milestones.size():
		var milestone := milestones[index]
		if milestone == null:
			problems.append("milestones[%d] fehlt." % index)
			continue
		for problem in milestone.validate():
			problems.append("milestones[%d]: %s" % [index, problem])
		if milestone.required_kills <= previous_kills:
			problems.append(
				(
					"milestones[%d]: required_kills %d muss größer sein als der Eintrag davor (%d)."
					% [index, milestone.required_kills, previous_kills]
				)
			)
		previous_kills = maxi(previous_kills, milestone.required_kills)
	return problems

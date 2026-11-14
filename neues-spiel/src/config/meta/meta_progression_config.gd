class_name MetaProgressionConfig
extends Resource
## Alles zu den Account-Meilensteinen (PRD Account-Meilensteine): die Meilensteine, die Boni und das
## Verhalten bei den Reset-Knöpfen, je eine eigene .tres zum Einstellen.

## Die Meilensteine mit ihren Kill-Schwellen und Punkten.
@export var milestones: MilestoneConfig
## Die Boni, auf die Punkte verteilt werden.
@export var bonus_pool: MetaBonusPoolConfig
## Was die Reset-Knöpfe mit dem Fortschritt machen.
@export var reset: MetaProgressionResetConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if milestones == null:
		problems.append("milestones fehlt.")
	else:
		for problem in milestones.validate():
			problems.append("milestones: %s" % problem)
	if bonus_pool == null:
		problems.append("bonus_pool fehlt.")
	else:
		for problem in bonus_pool.validate():
			problems.append("bonus_pool: %s" % problem)
	if reset == null:
		problems.append("reset fehlt.")
	return problems

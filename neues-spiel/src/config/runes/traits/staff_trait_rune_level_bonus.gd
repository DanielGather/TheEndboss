class_name StaffTraitRuneLevelBonus
extends StaffTraitDef
## Stabeigenschaft „Lehrmeister“ (PRD 4.4): Unterstützungs-Runen in diesem Stab wirken um einige
## Stufen höher, seit PRD Barriere/Schwarzglut/Verderben 6.3 auch über Stufe 3 hinaus (bis
## `RuneConfig.max_effective_level`). Platzhalter: {level_bonus}.

@export_group("Runenstufe")
## Um wie viele Stufen jede Unterstützungs-Rune höher wirkt (mindestens 1). Beispiel: 1.
@export var level_bonus: int = 1


func get_placeholder_values() -> Dictionary[String, String]:
	return {"level_bonus": str(level_bonus)}


func validate() -> Array[String]:
	var problems := validate_base()
	if level_bonus < 1:
		problems.append("level_bonus muss mindestens 1 sein (ist %d)." % level_bonus)
	return problems

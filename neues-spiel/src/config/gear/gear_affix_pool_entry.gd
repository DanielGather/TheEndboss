class_name GearAffixPoolEntry
extends Resource
## Ein Eintrag im Pool einer Item-Art: welcher Affix und wie häufig (PRD Item-Affixe 4.3).

## Die ID des Affixes in der `GearAffixConfig`. Pflicht.
@export var affix_id: StringName = &""
## Gewicht beim Ziehen (über 0). Ein seltener Affix hat ein Fünftel des normalen Gewichts.
@export var weight: float = 1.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	if affix_id == &"":
		problems.append("affix_id darf nicht leer sein.")
	problems.append_array(ConfigChecks.find_positive_problems("weight", weight))
	return problems

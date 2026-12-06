class_name GearCountAffixGate
extends Resource
## Ab welcher Stufe einer Quelle ein Stückzahl-Affix fallen kann (PRD Item-Affixe 4.5). Ein
## Stückzahl-Affix ohne Eintrag fällt bei dieser Quelle nie.

## Die ID des Stückzahl-Affixes in der `GearAffixConfig`. Pflicht.
@export var affix_id: StringName = &""
## Ab dieser Dungeon- oder Boss-Stufe (mindestens 1).
@export var from_tier: int = 1


func validate() -> Array[String]:
	var problems: Array[String] = []
	if affix_id == &"":
		problems.append("affix_id darf nicht leer sein.")
	if from_tier < 1:
		problems.append("from_tier muss mindestens 1 sein (ist %d)." % from_tier)
	return problems

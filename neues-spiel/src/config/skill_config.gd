class_name SkillConfig
extends Resource
## Level-Werte eines Skills (smeltingConfig und smithingConfig in TheIdle). Schmelzen und Schmieden
## haben dieselbe Form und je eine Datei; es gibt keinen Talentbaum und keine optionalen Felder.
## Rezept-Inhalte (Material, XP, Level) stehen nicht hier, sondern in den Rezepten.

@export_group("Level")
## Höchstes erreichbares Level des Skills.
@export var max_level: int = 20
## XP bis zum nächsten Level, als ganze Zahl (kein Centi-XP). Index 0 = Level 1 -> 2, der letzte
## Index = Level max_level-1 -> max_level. Länge = max_level - 1.
@export var xp_per_level: Array[int] = []


## Die Levelkurve dieses Skills (skillLevelCurves.ts in TheIdle ordnet dort Skill und Kurve zu).
func build_level_curve() -> LevelCurve:
	return LevelCurve.build_table_curve(xp_per_level)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_level < 1:
		problems.append("max_level muss mindestens 1 sein (ist %d)." % max_level)
	elif xp_per_level.size() != max_level - 1:
		problems.append(
			(
				"xp_per_level muss genau max_level - 1 (%d) Einträge haben, hat aber %d."
				% [max_level - 1, xp_per_level.size()]
			)
		)

	for step_index in xp_per_level.size():
		if xp_per_level[step_index] <= 0:
			problems.append(
				(
					"xp_per_level[%d] muss größer als 0 sein (ist %d)."
					% [step_index, xp_per_level[step_index]]
				)
			)
	return problems

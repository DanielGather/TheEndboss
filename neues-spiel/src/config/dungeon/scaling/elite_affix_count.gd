class_name EliteAffixCount
extends Resource
## Wie viele Affixe ein Elite ab einer Stufe bekommt (ein Eintrag von `affixCount` in
## PRD_Dungeon_Skalierung 8.1). Gilt von `from_tier` bis zum nächsten Eintrag.

@export_group("Anzahl")
## Ab dieser Stufe gilt der Eintrag (mindestens 1). Beispiel: 10.
@export var from_tier: int = 1
## Mindestanzahl Affixe (mindestens 0). Beispiel: 1.
@export var min_count: int = 1
## Höchstanzahl Affixe (mindestens `min_count`). Beispiel: 2.
@export var max_count: int = 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if from_tier < 1:
		problems.append("from_tier muss mindestens 1 sein (ist %d)." % from_tier)
	if min_count < 0:
		problems.append("min_count muss mindestens 0 sein (ist %d)." % min_count)
	if max_count < min_count:
		problems.append(
			"max_count (%d) darf nicht unter min_count (%d) liegen." % [max_count, min_count]
		)
	return problems

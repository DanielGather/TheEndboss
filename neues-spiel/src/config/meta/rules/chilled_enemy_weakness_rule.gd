class_name ChilledEnemyWeaknessRule
extends PassiveRuleDef
## Unterkühlte Gegner machen weniger Schaden (Frostweber, PRD Zauber, Auslöser, Runenwörter 4.8). Im
## Dungeon jeder Schlag, Pfeil und Schleimklumpen eines unterkühlten Gegners (eingefrorene greifen
## ohnehin nicht an); im Boss-Kampf aller Schaden an der Figur, solange die Frostleiste des Bosses
## gefüllt oder er spröde ist. Mehrere Regeln multiplizieren sich.

@export_group("Schaden")
## So viel Prozent weniger Schaden machen unterkühlte Gegner (über 0, unter 100). Beispiel: 8.
@export var damage_reduction_percent: float = 8.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems(
		"damage_reduction_percent", damage_reduction_percent
	)
	if damage_reduction_percent >= 100.0:
		problems.append("damage_reduction_percent muss unter 100 liegen.")
	return problems

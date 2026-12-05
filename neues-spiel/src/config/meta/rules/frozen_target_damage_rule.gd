class_name FrozenTargetDamageRule
extends PassiveRuleDef
## Mehr Schaden gegen eingefrorene Gegner (Frostweber, PRD Zauber, Auslöser, Runenwörter 4.8): auf
## jeden Treffer, nicht auf Takte. Im Boss-Kampf zählt ein sprödes Ziel als eingefroren.

@export_group("Schaden")
## So viel Prozent mehr Schaden gegen eingefrorene (im Boss-Kampf spröde) Gegner. Beispiel: 15.
@export var damage_percent: float = 15.0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("damage_percent", damage_percent)

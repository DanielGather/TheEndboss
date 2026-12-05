class_name BurningTargetDamageRule
extends PassiveRuleDef
## Mehr Schaden gegen brennende Gegner (Brandbeschleuniger, PRD Berufungen und Passivbaum 4.2): auf
## jeden Treffer, nicht auf Takte (Brand, Pfützen, Felder), im Dungeon und im Boss-Kampf.

@export_group("Schaden")
## So viel Prozent mehr Schaden gegen brennende Gegner. Beispiel: 10.
@export var damage_percent: float = 10.0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("damage_percent", damage_percent)

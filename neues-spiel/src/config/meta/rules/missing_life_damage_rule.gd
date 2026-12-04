class_name MissingLifeDamageRule
extends PassiveRuleDef
## Kernregel Schmerzrausch (Blutmagier, PRD Berufungen und Passivbaum 4.4): Der Schaden steigt mit
## dem fehlenden Leben, ohne Obergrenze (bei 1 % Leben fast +50 % mit dem Startwert). Gilt für
## Treffer, nicht für Takte; im Dungeon und im Boss-Kampf.

@export_group("Schaden")
## So viel Prozent mehr Schaden je Prozent fehlendes Leben. Beispiel: 0,5 (+1 % je 2 %).
@export var damage_percent_per_missing_percent: float = 0.5


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems(
		"damage_percent_per_missing_percent", damage_percent_per_missing_percent
	)

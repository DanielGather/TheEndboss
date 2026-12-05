class_name ConditionBoostRule
extends PassiveRuleDef
## Stärkere Zustände der Figur (PRD Berufungen und Passivbaum 4.2/4.3, 5.1): Brand hält länger und
## macht mehr Schaden, Schock hält länger (um Millisekunden oder Prozent) und lässt Krits auf
## geschockte Gegner mehr machen; Kälte verfällt langsamer und Einfrieren hält länger (Frostweber,
## PRD Zauber, Auslöser, Runenwörter 4.8; im Boss-Kampf Frostleiste und Spröde). Wirkt im
## Dungeon und im Boss-Kampf beim Auflegen (`CharacterRules.boost_status`), nach der Zustandsstärke
## und nach dem Nachbrenner. Mehrere Regeln zählen zusammen.

@export_group("Brand")
## So viele Millisekunden hält der Brand länger. Beispiel: 1000 (Trockenes Holz).
@export var burn_duration_bonus_ms: float = 0.0
## So viel Prozent mehr Brandschaden (auf den Schaden je Sekunde). Beispiel: 15 (Glutnest).
@export var burn_damage_bonus_percent: float = 0.0

@export_group("Schock")
## So viele Millisekunden hält der Schock länger. Beispiel: 2000 (Dauerstrom).
@export var shock_duration_bonus_ms: float = 0.0
## So viel Prozent länger hält der Schock (auf die Grunddauer, wie der Nachbrenner; die
## Millisekunden kommen danach dazu). Beispiel: 2 (kleiner Knoten Gewitter).
@export var shock_duration_bonus_percent: float = 0.0
## So viele Prozentpunkte mehr Schaden machen Krits auf geschockte Gegner (zum Zuschlag des
## Schocks). Beispiel: 10 (Überspannt).
@export var shock_crit_damage_bonus_percent: float = 0.0

@export_group("Frost")
## So viel Prozent langsamer verfällt die Kälte (im Boss-Kampf die Frostleiste), unter 100.
## Beispiel: 30 (Frostweber).
@export var chill_decay_slow_percent: float = 0.0
## So viele Millisekunden hält Einfrieren länger (im Boss-Kampf Spröde). Beispiel: 500.
@export var freeze_duration_bonus_ms: float = 0.0


func validate() -> Array[String]:
	var values: Dictionary[String, float] = {
		"burn_duration_bonus_ms": burn_duration_bonus_ms,
		"burn_damage_bonus_percent": burn_damage_bonus_percent,
		"shock_duration_bonus_ms": shock_duration_bonus_ms,
		"shock_duration_bonus_percent": shock_duration_bonus_percent,
		"shock_crit_damage_bonus_percent": shock_crit_damage_bonus_percent,
		"chill_decay_slow_percent": chill_decay_slow_percent,
		"freeze_duration_bonus_ms": freeze_duration_bonus_ms,
	}
	var problems: Array[String] = []
	var total := 0.0
	for field_name in values:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(field_name, values[field_name])
		)
		total += absf(values[field_name])
	if total == 0.0:
		problems.append("gibt nichts (alle Werte 0).")
	if chill_decay_slow_percent >= 100.0:
		problems.append("chill_decay_slow_percent muss unter 100 liegen.")
	return problems

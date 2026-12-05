class_name LowLifeRule
extends PassiveRuleDef
## Stärker mit wenig Leben (Blutmagier, PRD Berufungen und Passivbaum 4.4): Unter der Schwelle macht
## die Figur mehr Schaden (Wundfieber) und/oder ihr Lebensraub wirkt stärker (Zähne zeigen). Der
## Schaden gilt für Treffer, nicht für Takte; im Dungeon und im Boss-Kampf.

@export_group("Schwelle")
## Unter diesem Anteil des maximalen Lebens wirkt die Regel (0,5 = unter 50 %).
@export var life_threshold: float = 0.5

@export_group("Wirkung")
## So viel Prozent mehr Schaden unter der Schwelle. 0 = keiner. Beispiel: 10 (Wundfieber).
@export var damage_percent: float = 0.0
## So viel Prozent stärker wirkt der Lebensraub unter der Schwelle. 0 = gar nicht. Beispiel: 20 (ein
## Fünftel, Zähne zeigen).
@export var lifesteal_bonus_percent: float = 0.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(life_threshold) or life_threshold <= 0.0 or life_threshold > 1.0:
		problems.append(
			"life_threshold muss über 0 und höchstens 1 sein (ist %s)." % life_threshold
		)
	problems.append_array(ConfigChecks.find_non_negative_problems("damage_percent", damage_percent))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("lifesteal_bonus_percent", lifesteal_bonus_percent)
	)
	if damage_percent == 0.0 and lifesteal_bonus_percent == 0.0:
		problems.append("gibt nichts (damage_percent und lifesteal_bonus_percent sind 0).")
	return problems

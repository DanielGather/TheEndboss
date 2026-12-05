class_name SecondIgnitionEffect
extends AbilityUpgradeEffect
## Meisterkarte "Zweitzündung" der Zeitbombe (PRD Talentbäume der Zauber 7.4): Nach der Explosion
## legt die Zeitbombe an derselben Stelle einmal eine neue mit weniger Schaden (die zählt nicht zur
## Höchstzahl und legt keine weitere). Stufe 2: mehr Schaden.

@export_group("Zweitzündung")
## Schaden der neuen Zeitbombe in Prozent der alten (größer als 0, höchstens 100). Beispiel: 50
## auf Stufe 1, 100 auf Stufe 2.
@export var damage_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.rebirth_damage_percent = maxf(talents.rebirth_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_second_ignition(damage_percent)


func validate() -> Array[String]:
	return _find_percent_problems(damage_percent)

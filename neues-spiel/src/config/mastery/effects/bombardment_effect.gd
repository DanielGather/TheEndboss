class_name BombardmentEffect
extends AbilityUpgradeEffect
## Meisterkarte "Bombardement" der Springmine (PRD Talentbäume der Zauber 7.4): Jede Springmine
## teilt sich beim Sprung in zwei, die verschiedene Gegner anspringen, je mit weniger Schaden; ohne
## zweiten Gegner in Reichweite springt sie ungeteilt. Stufe 2: mehr Schaden.

@export_group("Bombardement")
## Schaden jeder Hälfte in Prozent der Mine (größer als 0, höchstens 100). Beispiel: 60 auf
## Stufe 1, 80 auf Stufe 2.
@export var damage_percent: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.split_damage_percent = maxf(talents.split_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_bombardment(damage_percent)


func validate() -> Array[String]:
	return _find_percent_problems(damage_percent)

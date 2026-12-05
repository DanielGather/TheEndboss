class_name TitanEffect
extends AbilityUpgradeEffect
## Meisterkarte "Titan" des Koloss (PRD Talentbäume der Zauber 7.3): Der Koloss bildet sich nach dem
## Erlöschen sofort neu (Opferglut und Wiederkehr lassen ihn weiter explodieren). Stufe 2: mehr
## Schaden.

@export_group("Titan")
## So viel Prozent mehr Schaden (0 = ohne, sonst größer als 0). Beispiel: 25 auf Stufe 2.
@export var damage_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.is_titan = true
	talents.titan_damage_percent = maxf(talents.titan_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_titan(damage_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_non_negative_problems("damage_percent", damage_percent)

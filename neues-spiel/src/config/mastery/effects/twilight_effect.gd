class_name TwilightEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Zwielicht" (Rang 5, Vertiefung der Irrlichter, PRD Talentbäume der Zauber
## 7.3): Tötet eine Kugel der Geister ihr Ziel, fliegt sie zum nächsten Gegner weiter (einmal je
## Kugel).

@export_group("Zwielicht")
## Schaden der weiterfliegenden Kugel in Prozent eines Stoßes (größer als 0, höchstens 100).
## Beispiel: 60.
@export var damage_percent: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.twilight_damage_percent = maxf(talents.twilight_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_twilight(damage_percent)


func validate() -> Array[String]:
	return _find_percent_problems(damage_percent)

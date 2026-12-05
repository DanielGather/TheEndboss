class_name HeatShieldEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Hitzeschild" (Rang 6, PRD Talentbäume der Zauber 7.2): Bei voller Hitze nimmt
## die Figur weniger Schaden (im selben Faktor wie Glaskern und Standhaft). Nur am Hauptzauber.

@export_group("Hitzeschild")
## So viel Prozent weniger Schaden (größer als 0, höchstens 100). Beispiel: 15.
@export var percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.beam_talents.shield_percent = maxf(tally.beam_talents.shield_percent, percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_shield(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)

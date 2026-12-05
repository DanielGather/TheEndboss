class_name BaptismOfFireEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Feuertaufe" (Rang 6, PRD Talentbäume der Zauber 7.3): Der erste Stoß eines
## neu gebildeten Geists macht ein Vielfaches (auch nach Wiederkehr und für Geister des Schwarms).

@export_group("Feuertaufe")
## Schaden des ersten Stoßes in Prozent eines Stoßes (größer als 0). Beispiel: 200.
@export var damage_percent: float = 200.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.baptism_damage_percent = maxf(talents.baptism_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_baptism(damage_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("damage_percent", damage_percent)

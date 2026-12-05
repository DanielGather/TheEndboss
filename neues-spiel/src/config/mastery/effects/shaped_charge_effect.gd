class_name ShapedChargeEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Hohlladung" (Rang 2, PRD Talentbäume der Zauber 7.4): Der Gegner, der die Mine
## durch Berührung zündet, nimmt mehr Schaden; zündet sie durch Höchstzahl, Kette oder Zeit, gibt es
## keinen solchen Gegner.

@export_group("Hohlladung")
## So viel Prozent des Schadens nimmt der Gegner, der die Mine berührt (größer als 0).
## Beispiel: 200 (doppelt).
@export var damage_percent: float = 200.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.toucher_damage_percent = maxf(talents.toucher_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.describe_shaped_charge(damage_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("damage_percent", damage_percent)

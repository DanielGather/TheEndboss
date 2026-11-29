class_name CooldownCostEffect
extends AbilityUpgradeEffect
## Ein Aufschlag auf die Abklingzeit (PRD Stäbe/Runen/Passivbaum 5.2): der Preis von Runen. Der
## `StaffLoadout` zählt die Aufschläge aller wirkenden Runen zusammen und erzeugt daraus einen
## Effekt; er steht in keiner `.tres`.

## Aufschlag in Prozent (über 0). Beispiel: 25 = die Abklingzeit ist 1,25-mal so lang.
var percent: float = 0.0


static func create(cost_percent: float) -> CooldownCostEffect:
	var effect := CooldownCostEffect.new()
	effect.percent = cost_percent
	return effect


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_cooldown_factor(1.0 + percent / 100.0)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_cooldown_cost(percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("percent", percent)

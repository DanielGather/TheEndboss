class_name SpiritLifetimeEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Langlebig" (Rang 1, PRD Talentbäume der Zauber 7.3): Die Geister leben
## länger, proportional (auch mit Opferglut, die Geister des Schwarms und der ausgelöste Geist).

@export_group("Langlebig")
## So viel Prozent länger leben die Geister (größer als 0). Beispiel: 33,3 (12 → 16 s).
@export var lifetime_percent: float = 33.333332


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.spirit_talents.lifetime_bonus_percent += lifetime_percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.describe_lifetime(lifetime_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("lifetime_percent", lifetime_percent)

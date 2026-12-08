class_name StandingAuraEffect
extends AbilityUpgradeEffect
## Pfad Hüter (PRD Karten, Builds und Entwicklungen 10.2): Steht die Figur still (mindestens
## `standing_ms`), haben ihre Auren den `radius_factor`-fachen Radius, bis sie sich bewegt. Gilt für
## jede Fähigkeit mit dem Tag Aura. Mehrere zählen nicht doppelt: Es gilt der größte Faktor.

@export_group("Aura")
## Faktor auf den Radius der Auren im Stand (über 1). Beispiel: 2 = doppelter Radius.
@export var radius_factor: float = 2.0
## So lange muss die Figur stillstehen, in Millisekunden (ab 0). Beispiel: 250.
@export var standing_ms: float = 250.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	if radius_factor > tally.standing_aura_factor:
		tally.standing_aura_factor = radius_factor
		tally.standing_aura_ms = standing_ms


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, AbilityTag.Tag.AURA)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_standing_aura(radius_factor)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(radius_factor) or radius_factor <= 1.0:
		problems.append("radius_factor muss über 1 liegen (ist %s)." % radius_factor)
	if not is_finite(standing_ms) or standing_ms < 0.0:
		problems.append("standing_ms darf nicht negativ sein.")
	return problems


func stacks_with_copies() -> bool:
	return false

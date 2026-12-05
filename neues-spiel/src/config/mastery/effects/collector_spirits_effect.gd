class_name CollectorSpiritsEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Sammelgeister" (Rang 6, PRD Talentbäume der Zauber 7.3): Wo ein Geist
## zustößt, sammelt er eine Weile EP- und Gold-Kugeln im Umkreis ein; sie fliegen zur Figur wie mit
## dem Magneten.

@export_group("Sammelgeister")
## Umkreis um den Ort des Stoßes (größer als 0). Beispiel: 80.
@export var radius_px: float = 80.0
## So lange sammelt der Geist dort, in Millisekunden (größer als 0; so erreicht er auch die Kugeln,
## die der Kill gerade fallen lässt). Beispiel: 600.
@export var hold_ms: float = 600.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.collect_radius_px = maxf(talents.collect_radius_px, radius_px)
	talents.collect_hold_ms = maxf(talents.collect_hold_ms, hold_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_collect(radius_px)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(ConfigChecks.find_positive_problems("hold_ms", hold_ms))
	return problems

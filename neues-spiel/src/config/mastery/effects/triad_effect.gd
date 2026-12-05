class_name TriadEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Dreiklang" (Rang 5, nur mit Zwillingspuls, PRD Talentbäume der Zauber 6):
## Jeder n-te Wurf (es zählen Würfe mit Treffern) hat einen Puls mehr.

@export_group("Dreiklang")
## Jeder so vielte Wurf hat einen Puls mehr (mindestens 2). Beispiel: 4.
@export var every: int = 4


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.pulse_talents.triad_every = every


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_triad(every)


func validate() -> Array[String]:
	if every < 2:
		return ["every muss mindestens 2 sein."] as Array[String]
	return [] as Array[String]

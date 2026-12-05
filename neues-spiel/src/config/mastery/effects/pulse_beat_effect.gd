class_name PulseBeatEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Taktgefühl" (Rang 2, PRD Talentbäume der Zauber 6): Jeder n-te Puls ist
## größer. Es zählen Pulse, die etwas getroffen haben (auch Kopien von Instabil und Zauberecho),
## nicht der Puls des Dornenschlags.

@export_group("Taktgefühl")
## Jeder so vielte Puls ist größer (mindestens 2). Beispiel: 3.
@export var every: int = 3
## So viel Prozent größer ist sein Radius (größer als 0). Beispiel: 50 = um die Hälfte.
@export var radius_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.pulse_talents.beat_every = every
	tally.pulse_talents.beat_radius_percent = radius_percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.describe_beat(every, radius_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_percent", radius_percent)
	if every < 2:
		problems.append("every muss mindestens 2 sein (ist %d)." % every)
	return problems

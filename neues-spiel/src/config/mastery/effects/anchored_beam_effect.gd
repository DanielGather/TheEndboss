class_name AnchoredBeamEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Verankert" (Rang 2, PRD Talentbäume der Zauber 7.2): Steht die Figur eine
## Weile still, kommt der Takt schneller, bis sie sich bewegt. Nur am Hauptzauber (der gebundene
## Strahl kennt den Stand der Figur nicht).

@export_group("Verankert")
## So lange in Millisekunden nicht bewegt gilt als Stand (größer als 0; wie Ruhige Hand). Beispiel:
## 500.
@export var standing_ms: float = 500.0
## So viel Prozent schneller kommt der Takt im Stand (größer als 0, höchstens 100). Beispiel: 20
## (150 → 125 ms).
@export var tick_speed_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.standing_ms = maxf(talents.standing_ms, standing_ms)
	talents.anchor_speed_percent = maxf(talents.anchor_speed_percent, tick_speed_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.describe_anchored(standing_ms, tick_speed_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("standing_ms", standing_ms)
	problems.append_array(_find_percent_problems(tick_speed_percent))
	return problems

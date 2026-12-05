class_name BurnInEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Festbrennen" (Rang 3, nach Verankert, PRD Talentbäume der Zauber 7.2): Im
## Stand hält der Strahl sein Ziel: Es ist langsamer, solange er es trifft (jeder Takt frischt die
## Verlangsamung auf; mit einer stärkeren am Gegner gilt die). Nur am Hauptzauber.

@export_group("Festbrennen")
## So lange in Millisekunden nicht bewegt gilt als Stand (größer als 0; wie Verankert). Beispiel:
## 500.
@export var standing_ms: float = 500.0
## So viel Prozent langsamer ist das Ziel (größer als 0, höchstens 100). Beispiel: 40.
@export var slow_percent: float = 40.0
## So lange hält die Verlangsamung nach jedem Takt an, in Millisekunden (größer als 0; etwas länger
## als ein Takt, damit sie ohne Lücke hält). Beispiel: 300.
@export var slow_ms: float = 300.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.standing_ms = maxf(talents.standing_ms, standing_ms)
	talents.burn_in_slow_percent = maxf(talents.burn_in_slow_percent, slow_percent)
	talents.burn_in_slow_ms = maxf(talents.burn_in_slow_ms, slow_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.describe_burn_in(slow_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("standing_ms", standing_ms)
	problems.append_array(_find_percent_problems(slow_percent))
	problems.append_array(ConfigChecks.find_positive_problems("slow_ms", slow_ms))
	return problems

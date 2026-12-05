class_name DugInEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Eingegraben" (Rang 8, PRD Talentbäume der Zauber 7.4): Steht die Figur eine
## Weile still, legt sie Minen schneller, bis sie sich bewegt. Nur am Hauptzauber.

@export_group("Eingegraben")
## So lange muss die Figur stillstehen, in Millisekunden (größer als 0). Beispiel: 500.
@export var standing_ms: float = 500.0
## So viel Prozent schneller legen (größer als 0). Beispiel: 30.
@export var speed_percent: float = 30.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.dig_in_standing_ms = standing_ms
	talents.dig_in_speed_percent = maxf(talents.dig_in_speed_percent, speed_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_dug_in(standing_ms, speed_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("standing_ms", standing_ms)
	problems.append_array(ConfigChecks.find_positive_problems("speed_percent", speed_percent))
	return problems

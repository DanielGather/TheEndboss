class_name ChainEnduranceEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Dauerläufer" (Rang 5 nach Wanderfunke, PRD Talentbäume der Zauber 5; anders
## als im PRD, damit es sich von Leitfähig abhebt): Der Wanderfunke läuft länger, er endet erst
## unter einem kleineren Anteil des ersten Treffers.

@export_group("Dauerläufer")
## Der Wanderfunke endet erst unter so viel Prozent des ersten Treffers (größer als 0, höchstens
## 100; kleiner als beim Wanderfunken). Beispiel: 10.
@export var end_percent: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	if talents.endurance_end_percent <= 0.0:
		talents.endurance_end_percent = end_percent
		return
	talents.endurance_end_percent = minf(talents.endurance_end_percent, end_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_endurance(end_percent)


func validate() -> Array[String]:
	return _find_percent_problems(end_percent)

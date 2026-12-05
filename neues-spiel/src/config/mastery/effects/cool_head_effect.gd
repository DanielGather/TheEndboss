class_name CoolHeadEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Kühler Kopf" (Rang 6, PRD Talentbäume der Zauber 7.2): Beim Strahlen ist die
## Figur weniger langsam. Nur am Hauptzauber.

@export_group("Kühler Kopf")
## So viel Prozent langsamer statt der Config (größer als 0, höchstens 100). Beispiel: 10
## (statt 20).
@export var slow_percent: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	var current := talents.cool_slow_percent
	talents.cool_slow_percent = slow_percent if current <= 0.0 else minf(current, slow_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_cool_head(slow_percent)


func validate() -> Array[String]:
	return _find_percent_problems(slow_percent)

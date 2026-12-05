class_name PlasmaFlameEffect
extends AbilityUpgradeEffect
## Meisterkarte "Plasmaflamme" des Schweißbrenners (PRD Talentbäume der Zauber 7.2): Die Hitze des
## Brenners steigt höher (Überhitzen setzt darauf auf). Stufe 2: Mit dem Brenner ist die Figur beim
## Strahlen nicht langsamer.

@export_group("Plasmaflamme")
## Höchste Hitze des Brenners in Prozent (größer als 0). Beispiel: 200 (statt 100).
@export var max_heat_percent: float = 200.0
## Ist die Figur mit dem Brenner beim Strahlen nicht langsamer? Beispiel: an auf Stufe 2.
@export var without_slow: bool = false


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.plasma_max_percent = maxf(talents.plasma_max_percent, max_heat_percent)
	talents.plasma_without_slow = talents.plasma_without_slow or without_slow


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_plasma(max_heat_percent, without_slow)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("max_heat_percent", max_heat_percent)

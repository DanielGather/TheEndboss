class_name SpectrumEffect
extends AbilityUpgradeEffect
## Meisterkarte "Spektrum" des Prismas (PRD Talentbäume der Zauber 7.2): Die Nebenstrahlen des
## Prismas tragen die Elemente, die der Strahl nicht hat (der dritte wieder seins), und legen deren
## Zustand auf. Stufe 2 hebt ihren Schaden.

@export_group("Spektrum")
## Schaden eines Nebenstrahls in Prozent statt dem des Prismas (0 = unverändert, sonst höchstens
## 100). Beispiel: 50 auf Stufe 2.
@export var damage_percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.has_spectrum = true
	talents.prism_damage_percent = maxf(talents.prism_damage_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_spectrum(damage_percent)


func validate() -> Array[String]:
	if damage_percent == 0.0:
		return [] as Array[String]
	return _find_percent_problems(damage_percent)

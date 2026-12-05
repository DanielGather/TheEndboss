class_name IceBirthEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Eisgeburt" (Rang 8, PRD Talentbäume der Zauber 7.1): Stirbt ein eingefrorener
## Gegner, fliegt aus ihm eine Lanze mit einem Anteil des Schadens zum nächsten Gegner (eigener
## Krit-Wurf, ohne Form, kein Wurf), höchstens so viele je Sekunde; sie löst keine Eisgeburt aus.

@export_group("Eisgeburt")
## Schaden der Lanze in Prozent eines Wurfs (größer als 0, höchstens 100). Beispiel: 50.
@export var damage_percent: float = 50.0
## Höchstens so viele Lanzen je Sekunde (mindestens 1). Beispiel: 2.
@export var max_per_s: int = 2


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.birth_damage_percent = maxf(talents.birth_damage_percent, damage_percent)
	talents.birth_max_per_s = maxi(talents.birth_max_per_s, max_per_s)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_ice_birth(damage_percent, max_per_s)


func validate() -> Array[String]:
	var problems := _find_percent_problems(damage_percent)
	if max_per_s < 1:
		problems.append("max_per_s muss mindestens 1 sein (ist %d)." % max_per_s)
	return problems

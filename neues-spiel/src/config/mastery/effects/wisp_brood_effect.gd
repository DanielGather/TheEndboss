class_name WispBroodEffect
extends AbilityUpgradeEffect
## Meisterkarte "Lichterbrut" der Irrlichter (PRD Talentbäume der Zauber 7.3): Jede Kugel der
## Geister, die trifft, lässt ein kleines Irrlicht am Ort, das je Takt eine Kugel auf den nächsten
## Gegner schießt (löst nichts weiter aus); höchstens so viele zugleich.

@export_group("Lichterbrut")
## So lange bleibt ein Irrlicht, in Millisekunden (größer als 0). Beispiel: 3000.
@export var lifetime_ms: float = 3000.0
## Schaden seiner Kugel in Prozent eines Stoßes (größer als 0, höchstens 100). Beispiel: 30.
@export var damage_percent: float = 30.0
## Höchstens so viele Irrlichter zugleich (mindestens 1). Beispiel: 4.
@export var max_count: int = 4


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.brood_lifetime_ms = maxf(talents.brood_lifetime_ms, lifetime_ms)
	talents.brood_damage_percent = maxf(talents.brood_damage_percent, damage_percent)
	talents.brood_max_count = maxi(talents.brood_max_count, max_count)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_brood(lifetime_ms, damage_percent, max_count)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("lifetime_ms", lifetime_ms)
	problems.append_array(_find_percent_problems(damage_percent))
	if max_count < 1:
		problems.append("max_count muss mindestens 1 sein (ist %d)." % max_count)
	return problems
